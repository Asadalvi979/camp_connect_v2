import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:file_selector/file_selector.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../backend/academic_catalog.dart';
import '../backend/authorized_refresh.dart';
import 'academic_document.dart' show exportDocument;
import 'project_fields.dart';
import 'registration_options.dart';
import '../local/draft_editor.dart';
import '../local/store.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'campus_links.dart';
import 'ui_components.dart';
import 'project_presentation.dart';
part 'project_views.dart';

mixin ProjectActions<T extends StatefulWidget> on State<T> {
  bool busy = false;
  Future<bool> act(String function, Map<String, dynamic> data) async {
    if (!mounted || busy) return false;
    setState(() => busy = true);
    try {
      await campusAction(function, data);
      refreshCampusData();
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
                  : 'Request failed. Please retry.',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

Future<String?> projectPrompt(
  BuildContext context,
  String title,
  String label,
  int max,
) async {
  String value = '';
  final key = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Form(
        key: key,
        child: TextFormField(
          autofocus: true,
          maxLength: max,
          maxLines: 4,
          decoration: InputDecoration(labelText: label),
          onChanged: (v) => value = v.trim(),
          validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(c, value);
          },
          child: const Text('Submit'),
        ),
      ],
    ),
  );
}

// Desktop Material density can otherwise reduce a 48-pixel project action to 40.
Widget _projectControls(BuildContext context, WidgetBuilder content) => Theme(
  data: Theme.of(context).copyWith(
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  ),
  child: Builder(builder: content),
);

Future<bool> projectConfirm(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> openProjectDraft(
  BuildContext context, {
  bool offline = false,
}) async {
  DraftEditor? editor;
  try {
    editor = await DraftEditor.open('project', 'project');
    editor.guard();
    final fields = {...?editor.data?.fields};
    if (fields['applicationDeadline'] is String) {
      fields['applicationDeadline'] = DateTime.tryParse(
        fields['applicationDeadline'],
      )?.toLocal();
    }
    if (!context.mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProjectEditor(editor: editor, data: fields, offline: offline),
      ),
    );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(localFailure(e).message)));
    }
  } finally {
    editor?.dispose();
  }
}

class ProjectEditor extends StatefulWidget {
  const ProjectEditor({
    super.key,
    this.id,
    this.data,
    this.editor,
    this.offline = false,
  });
  final DraftEditor? editor;
  final bool offline;
  final String? id;
  final Map<String, dynamic>? data;
  @override
  State<ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState extends State<ProjectEditor> with ProjectActions {
  final form = GlobalKey<FormState>();
  bool showValidation = false;
  late final id = widget.id ?? campusStore.collection('projects').doc().id;
  late final controllers = {
    for (final key in [
      'title',
      'description',
      'outcome',
      'duration',
      'skills',
      'roles',
    ])
      key: TextEditingController(text: widget.data?[key] ?? ''),
  };
  late int capacity = widget.data?['capacity'] ?? 4;
  late String? difficulty = widget.data?['difficulty'];
  late CatalogItem? category = widget.data?['categoryId'] == null
      ? null
      : CatalogItem.fromJson({
          'id': widget.data!['categoryId'],
          'kind': 'category',
          'name': widget.data!['category'] ?? 'Project category',
        });
  late DateTime? applicationDeadline =
      (widget.data?['applicationDeadline'] as DateTime?);
  late final links = {
    for (final key in ['githubUrl', 'figmaUrl', 'demoUrl'])
      key: TextEditingController(text: widget.data?[key] ?? ''),
  };
  @override
  void initState() {
    super.initState();
    for (final c in [...controllers.values, ...links.values]) {
      c.addListener(changed);
    }
  }

  Fields get fields => {
    'capacity': capacity,
    'categoryId': category?.id.value,
    'category': category?.name,
    'difficulty': difficulty,
    'applicationDeadline': applicationDeadline?.toUtc().toIso8601String(),
    for (final e in [...controllers.entries, ...links.entries])
      e.key: e.value.text,
  };
  bool get editing => !busy && widget.editor?.unconfirmed != true;

  void changed() {
    if (editing) widget.editor?.change(fields);
  }

  void updateField(VoidCallback change) {
    setState(change);
    changed();
  }

  Future<void> pickDeadline() async {
    final now = DateTime.now();
    final initial =
        applicationDeadline != null && applicationDeadline!.isAfter(now)
        ? applicationDeadline!
        : now.add(const Duration(days: 7));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time != null && mounted) {
      updateField(
        () => applicationDeadline = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Map<String, dynamic> get payload => {
    'id': id,
    if (widget.id != null) 'revision': widget.data?['revision'],
    'capacity': capacity,
    'categoryId': category?.id.value,
    'category': category?.name,
    'difficulty': difficulty,
    'applicationDeadline': applicationDeadline?.toUtc().toIso8601String(),
    for (final e in controllers.entries) e.key: e.value.text.trim(),
    for (final e in links.entries) e.key: e.value.text.trim(),
  };
  Future<void> previewProject() async {
    if (widget.editor?.unconfirmed == true) {
      await publishProject();
      return;
    }
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      setState(() => showValidation = true);
      await Scrollable.ensureVisible(invalid.first.context, alignment: .15);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProjectOverview(
                data: {
                  ...payload,
                  'status':
                      widget.data?['status'] ??
                      (capacity == 1 ? 'Team Full' : 'Open'),
                  'memberCount': widget.data?['memberCount'] ?? 1,
                  'applicationDeadline': applicationDeadline,
                  'ownerName': widget.data?['ownerName'] ?? 'You',
                  'ownerCategory': widget.data?['ownerCategory'],
                  'members': widget.data?['members'] ?? ['owner'],
                },
                preview: true,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Keep editing'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(
                      widget.id == null ? 'Publish project' : 'Save changes',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await publishProject();
  }

  Future<void> publishProject() async {
    final editor = widget.editor;
    if (editor == null) {
      if (await act('saveProject', {...payload}..remove('category')) &&
          mounted) {
        Navigator.pop(context);
      }
      return;
    }
    if (!editor.unconfirmed) changed();
    setState(() => busy = true);
    try {
      await editor.submit((_) => {...fields}..remove('category'));
      refreshCampusData();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Project published')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException ? e.message : localFailure(e).message,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final c in [...controllers.values, ...links.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget projectText(String key, String label, int limit, {int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controllers[key],
          enabled: editing,
          maxLength: limit,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
          validator: (value) {
            final input = value?.trim() ?? '';
            if (input.isEmpty) {
              return 'Enter ${label.split(' (').first.toLowerCase()}.';
            }
            return null;
          },
        ),
      );
  Future<void> saveAndExit() async {
    try {
      await widget.editor!.flush();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(localFailure(e).message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => _projectControls(context, _content);

  Widget _content(BuildContext context) => DraftExitGuard(
    editor: widget.editor,
    busy: busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.id == null ? 'Create project' : 'Edit project'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 64),
                    children: [
                      Form(
                        key: form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionHeading('Project details'),
                            if (showValidation)
                              Semantics(
                                liveRegion: true,
                                child: const Text(
                                  'Review the marked fields before previewing.',
                                ),
                              ),
                            projectText(
                              'title',
                              'Project title (required)',
                              120,
                            ),
                            _ProjectCategoryField(
                              value: category,
                              enabled: editing && !widget.offline,
                              onChanged: (v) => updateField(() => category = v),
                            ),
                            projectText(
                              'description',
                              'Description (required)',
                              2000,
                              lines: 4,
                            ),
                            projectText(
                              'outcome',
                              'Expected outcome (required)',
                              2000,
                              lines: 3,
                            ),
                            const SizedBox(height: 24),
                            const SectionHeading('Team requirements'),
                            for (final key in ['skills', 'roles'])
                              ProjectTermsField(
                                key: ValueKey(key),
                                value: controllers[key]!,
                                enabled: editing,
                                label: key == 'skills'
                                    ? 'Required skills'
                                    : 'Available team roles',
                              ),
                            TextFormField(
                              initialValue: capacity.toString(),
                              enabled: editing,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText:
                                    'Team size including creator (required)',
                              ),
                              onChanged: (v) {
                                capacity = int.tryParse(v) ?? 0;
                                changed();
                              },
                              validator: (v) =>
                                  capacity <
                                          (widget.data?['memberCount'] ?? 1) ||
                                      capacity > 2147483647
                                  ? 'Enter a positive team size that fits the current members.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            ProjectChoiceField(
                              label: 'Difficulty (required)',
                              items: projectDifficulties,
                              value: difficulty,
                              error: 'Choose a difficulty.',
                              onChanged: !editing
                                  ? null
                                  : (v) => updateField(() => difficulty = v),
                            ),
                            const SizedBox(height: 24),
                            const SectionHeading('Additional information'),
                            TextFormField(
                              controller: controllers['duration'],
                              maxLength: 300,
                              enabled: editing,
                              decoration: const InputDecoration(
                                labelText: 'Expected duration (optional)',
                                hintText: 'For example, six weeks',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: !editing ? null : pickDeadline,
                                  icon: const Icon(Icons.event_outlined),
                                  label: Text(
                                    applicationDeadline == null
                                        ? 'Set application deadline'
                                        : 'Apply by ${applicationDeadline!.day}/${applicationDeadline!.month}/${applicationDeadline!.year} · ${TimeOfDay.fromDateTime(applicationDeadline!).format(context)}',
                                  ),
                                ),
                                if (applicationDeadline != null)
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => updateField(
                                            () => applicationDeadline = null,
                                          ),
                                    child: const Text('No deadline'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            for (final e in links.entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: TextFormField(
                                  controller: e.value,
                                  enabled: editing,
                                  maxLength: 500,
                                  keyboardType: TextInputType.url,
                                  decoration: InputDecoration(
                                    labelText: {
                                      'githubUrl': 'GitHub link (optional)',
                                      'figmaUrl': 'Figma link (optional)',
                                      'demoUrl': 'Demo link (optional)',
                                    }[e.key],
                                    hintText: 'https://',
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return null;
                                    }
                                    return campusHttpsLink(value) != null
                                        ? null
                                        : 'Enter a valid HTTPS link.';
                                  },
                                ),
                              ),
                            if (widget.editor != null)
                              DraftControls(
                                widget.editor!,
                                disabled: busy,
                                offline: widget.offline,
                                close: () => Navigator.pop(context),
                              ),
                            if (widget.offline)
                              const Text(
                                'Offline editing · publication requires verified access.',
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: OverflowBar(
                spacing: 8,
                children: [
                  if (widget.editor != null)
                    OutlinedButton(
                      onPressed: busy ? null : saveAndExit,
                      child: const Text('Save and exit'),
                    ),
                  FilledButton(
                    onPressed: busy || widget.offline ? null : previewProject,
                    child: Text(
                      busy
                          ? 'Saving…'
                          : widget.editor?.unconfirmed == true
                          ? 'Check original submission'
                          : 'Preview project',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
