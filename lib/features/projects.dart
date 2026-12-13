import '../local/draft_editor.dart';
import '../local/store.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'campus_links.dart';
import 'ui_components.dart';
import 'project_presentation.dart';

mixin ProjectActions<T extends StatefulWidget> on State<T> {
  bool busy = false;
  Future<bool> act(String function, Map<String, dynamic> data) async {
    if (!mounted || busy) return false;
    setState(() => busy = true);
    try {
      await campusAction(function, data);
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

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});
  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  String search = '', filter = 'All';
  int limit = 30;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Build something together',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text('Find a campus project, share your skills and form a team.'),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () => openProjectDraft(context),
            icon: const Icon(Icons.add),
            label: const Text('Create project'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyProjectApplications()),
            ),
            child: const Text('My applications'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          labelText: 'Search loaded projects',
          prefixIcon: Icon(Icons.search),
        ),
        onChanged: (v) => setState(() => search = v.toLowerCase().trim()),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final value in ['All', 'Open', 'My team', 'Owned'])
            ChoiceChip(
              label: Text(value),
              selected: filter == value,
              onSelected: (_) => setState(() => filter = value),
            ),
          const SizedBox(height: 12),
        ],
      ),
      StreamBuilder<CampusRows>(
        stream: campusStore
            .collection('projects')
            .where('visibility', isEqualTo: 'Published')
            .orderBy('createdAt', descending: true)
            .limit(limit)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Unable to load projects. Please check your connection.',
            );
          }
          if (!snapshot.hasData) {
            return const CampusLoading();
          }
          final uid = campusAuth.currentUser!.id;
          final all = snapshot.data!.docs;
          final docs = all.where((doc) {
            final d = doc.data();
            return '${d['title']} ${d['description']} ${d['skills']} ${d['roles']}'
                    .toLowerCase()
                    .contains(search) &&
                (filter == 'All' ||
                    filter == 'Open' &&
                        d['status'] == 'Open' &&
                        !projectDeadlinePassed(d) &&
                        (d['members'] as List).length < d['capacity'] ||
                    filter == 'My team' &&
                        (d['members'] as List).contains(uid) ||
                    filter == 'Owned' && d['ownerId'] == uid);
          }).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No matching projects in the loaded results. Create one or load more.',
                  ),
                ),
              CampusGrid(
                children: [
                  for (final doc in docs)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ProjectOverview(data: doc.data(), compact: true),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProjectDetail(id: doc.id),
                                ),
                              ),
                              child: const Text('View project'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (all.length >= limit)
                TextButton(
                  onPressed: () => setState(() => limit += 30),
                  child: const Text('Load more projects'),
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Search and filters apply to loaded projects. Team size includes the owner.',
                ),
              ),
            ],
          );
        },
      ),
    ],
  );
}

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
    for (final key in ['title', 'description', 'skills', 'roles'])
      key: TextEditingController(text: widget.data?[key] ?? ''),
  };
  late int capacity = widget.data?['capacity'] ?? 4;
  late String status = widget.data?['status'] ?? 'Open';
  late String category = widget.data?['category'] ?? 'General';
  late String projectType = widget.data?['projectType'] ?? 'Personal';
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
    'status': status,
    'category': category,
    'projectType': projectType,
    'applicationDeadline': applicationDeadline?.toUtc().toIso8601String(),
    for (final e in [...controllers.entries, ...links.entries])
      e.key: e.value.text,
  };
  void changed() => widget.editor?.change(fields);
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
    'capacity': capacity,
    'status': status,
    'category': category,
    'projectType': projectType,
    'applicationDeadline': applicationDeadline?.toUtc().toIso8601String(),
    for (final e in controllers.entries) e.key: e.value.text.trim(),
    for (final e in links.entries) e.key: e.value.text.trim(),
  };
  Future<void> previewProject() async {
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
    final editor = widget.editor;
    if (editor == null) {
      if (await act('saveProject', payload) && mounted) Navigator.pop(context);
      return;
    }
    setState(() => busy = true);
    try {
      changed();
      await editor.submit((_) => {...fields});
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
          enabled: !busy,
          maxLength: limit,
          maxLines: lines,
          decoration: InputDecoration(labelText: label),
          validator: (v) =>
              (v ?? '').split(',').every((part) => part.trim().isEmpty)
              ? 'Enter ${label.split(' (').first.toLowerCase()}.'
              : null,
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
  Widget build(BuildContext context) => DraftExitGuard(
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
                            DropdownButtonFormField<String>(
                              initialValue: category,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Category',
                              ),
                              items: [
                                for (final v in projectCategories)
                                  DropdownMenuItem(value: v, child: Text(v)),
                              ],
                              onChanged: busy
                                  ? null
                                  : (v) => updateField(() => category = v!),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: projectType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Project type',
                              ),
                              items: [
                                for (final v in projectTypes)
                                  DropdownMenuItem(value: v, child: Text(v)),
                              ],
                              onChanged: busy
                                  ? null
                                  : (v) => updateField(() => projectType = v!),
                            ),
                            const SizedBox(height: 16),
                            projectText(
                              'description',
                              'Description (required)',
                              2000,
                              lines: 4,
                            ),
                            const Text(
                              'Separate expected outcomes will be available with the full project form. You can describe your outcome above.',
                            ),
                            const SizedBox(height: 24),
                            const SectionHeading('Team requirements'),
                            for (final key in ['skills', 'roles']) ...[
                              projectText(
                                key,
                                key == 'skills'
                                    ? 'Required skills (comma-separated)'
                                    : 'Available team roles (comma-separated)',
                                300,
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: controllers[key]!,
                                builder: (context, value, _) {
                                  final entries = value.text
                                      .split(',')
                                      .map((v) => v.trim())
                                      .where((v) => v.isNotEmpty)
                                      .toList();
                                  return Wrap(
                                    spacing: 6,
                                    children: [
                                      for (var i = 0; i < entries.length; i++)
                                        InputChip(
                                          label: Text(entries[i]),
                                          deleteButtonTooltipMessage:
                                              'Remove ${entries[i]}',
                                          onDeleted: busy
                                              ? null
                                              : () {
                                                  final remaining = [...entries]
                                                    ..removeAt(i);
                                                  controllers[key]!.text =
                                                      remaining.join(', ');
                                                },
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              initialValue: capacity,
                              decoration: const InputDecoration(
                                labelText: 'Team size (including owner)',
                              ),
                              items: [
                                for (int i = 2; i <= 20; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text('$i members'),
                                  ),
                              ],
                              onChanged: busy
                                  ? null
                                  : (v) => updateField(() => capacity = v!),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Difficulty selection is pending support in published projects.',
                            ),
                            const SizedBox(height: 24),
                            const SectionHeading('Additional information'),
                            const Text(
                              'Deadline and links are optional. A separate duration field is pending support.',
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: busy ? null : pickDeadline,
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
                                  enabled: !busy,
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
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: status,
                              decoration: const InputDecoration(
                                labelText: 'Project status',
                              ),
                              items: [
                                for (final s in ['Open', 'Closed', 'Completed'])
                                  DropdownMenuItem(value: s, child: Text(s)),
                              ],
                              onChanged: busy
                                  ? null
                                  : (v) => updateField(() => status = v!),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Closed stops new applications and acceptance. Completed also makes team discussion read-only.',
                            ),
                            const SizedBox(height: 20),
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
                    child: Text(busy ? 'Saving…' : 'Preview project'),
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

class ProjectDetail extends StatefulWidget {
  const ProjectDetail({super.key, required this.id});
  final String id;
  @override
  State<ProjectDetail> createState() => _ProjectDetailState();
}

class _ProjectDetailState extends State<ProjectDetail> with ProjectActions {
  int applicationLimit = 30;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Project details')),
    body: StreamBuilder<CampusRecord>(
      stream: campusStore.doc('projects/${widget.id}').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError || snapshot.hasData && !snapshot.data!.exists) {
          return const Center(child: Text('Project unavailable or removed.'));
        }
        if (!snapshot.hasData) {
          return const CampusLoading();
        }
        final d = snapshot.data!.data()!, uid = campusAuth.currentUser!.id;
        final owner = d['ownerId'] == uid,
            members = List<String>.from(d['members']),
            names = Map<String, dynamic>.from(d['memberNames']);
        final team = members.contains(uid);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: ProjectOverview(data: d),
                  ),
                ),
                const SizedBox(height: 12),
                if (busy) const LinearProgressIndicator(),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (owner)
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProjectEditor(id: widget.id, data: d),
                                ),
                              ),
                        child: const Text('Edit project'),
                      ),
                    if (team)
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProjectDiscussion(id: widget.id),
                          ),
                        ),
                        icon: const Icon(Icons.forum_outlined),
                        label: const Text('Team discussion'),
                      ),
                    if (team && !owner)
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () async {
                                if (await projectConfirm(
                                  context,
                                  'Leave this project team?',
                                )) {
                                  await act('leaveProjectTeam', {
                                    'id': widget.id,
                                  });
                                }
                              },
                        child: const Text('Leave team'),
                      ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              final reason = await projectPrompt(
                                context,
                                'Report project',
                                'Reason',
                                500,
                              );
                              if (reason != null &&
                                  await act('reportProject', {
                                    'id': widget.id,
                                    'reason': reason,
                                  }) &&
                                  context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Report sent to administrators.',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: const Text('Report project'),
                    ),
                  ],
                ),
                if (!team)
                  StreamBuilder<CampusRows>(
                    stream: campusStore
                        .collection('projectApplications')
                        .where('applicantId', isEqualTo: uid)
                        .where('projectId', isEqualTo: widget.id)
                        .limit(1)
                        .snapshots(),
                    builder: (context, s) {
                      if (s.hasError) {
                        return const Text('Unable to load your application.');
                      }
                      if (!s.hasData) return const LinearProgressIndicator();
                      final a = s.data!.docs.isEmpty
                          ? null
                          : s.data!.docs.first;
                      final canApply =
                          a == null ||
                          ['Withdrawn', 'Left'].contains(a['status']);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (a != null)
                            Text('Your application: ${a['status']}'),
                          if (a != null && a['status'] == 'Pending')
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => act('reviewProjectApplication', {
                                      'id': a.id,
                                      'decision': 'withdraw',
                                    }),
                              child: const Text('Withdraw application'),
                            ),
                          if (canApply &&
                              d['status'] == 'Open' &&
                              !projectDeadlinePassed(d) &&
                              members.length < d['capacity'])
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final message = await projectPrompt(
                                        context,
                                        'Apply to project',
                                        'Your skills and interest',
                                        1000,
                                      );
                                      if (message != null) {
                                        await act('applyToProject', {
                                          'id': widget.id,
                                          'message': message,
                                        });
                                      }
                                    },
                              child: const Text('Apply to join'),
                            ),
                          if (projectDeadlinePassed(d) ||
                              d['status'] != 'Open' ||
                              members.length >= d['capacity'])
                            const Text(
                              'This project is not accepting applications right now.',
                            ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 24),
                Text(
                  'Project team',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final member in members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: MemberAvatar(names[member] ?? 'Member'),
                    title: Text(names[member] ?? 'Member'),
                    subtitle: member == d['ownerId']
                        ? const Text('Owner')
                        : null,
                    trailing: owner && member != uid
                        ? IconButton(
                            tooltip: 'Remove member',
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: busy
                                ? null
                                : () async {
                                    if (await projectConfirm(
                                      context,
                                      'Remove ${names[member]} from the team?',
                                    )) {
                                      await act('leaveProjectTeam', {
                                        'id': widget.id,
                                        'memberId': member,
                                      });
                                    }
                                  },
                          )
                        : null,
                  ),
                if (owner) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Applications',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  StreamBuilder<CampusRows>(
                    stream: campusStore
                        .collection('projectApplications')
                        .where('projectId', isEqualTo: widget.id)
                        .where('ownerId', isEqualTo: uid)
                        .limit(applicationLimit)
                        .snapshots(),
                    builder: (context, s) {
                      if (s.hasError) {
                        return const Text('Unable to load applications.');
                      }
                      if (!s.hasData) return const LinearProgressIndicator();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (s.data!.docs.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No applications yet.'),
                            ),
                          for (final a in s.data!.docs)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a['applicantName'],
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    StatusPill(a['status']),
                                    const SizedBox(height: 8),
                                    Text(a['message']),
                                    if (a['status'] == 'Pending')
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          FilledButton(
                                            onPressed:
                                                busy ||
                                                    d['status'] != 'Open' ||
                                                    members.length >=
                                                        d['capacity']
                                                ? null
                                                : () => act(
                                                    'reviewProjectApplication',
                                                    {
                                                      'id': a.id,
                                                      'decision': 'accept',
                                                    },
                                                  ),
                                            child: const Text('Accept'),
                                          ),
                                          OutlinedButton(
                                            onPressed: busy
                                                ? null
                                                : () => act(
                                                    'reviewProjectApplication',
                                                    {
                                                      'id': a.id,
                                                      'decision': 'reject',
                                                    },
                                                  ),
                                            child: const Text('Reject'),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          if (s.data!.docs.length >= applicationLimit)
                            TextButton(
                              onPressed: () =>
                                  setState(() => applicationLimit += 30),
                              child: const Text('Load more applications'),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

class MyProjectApplications extends StatefulWidget {
  const MyProjectApplications({super.key});
  @override
  State<MyProjectApplications> createState() => _MyProjectApplicationsState();
}

class _MyProjectApplicationsState extends State<MyProjectApplications>
    with ProjectActions {
  int limit = 30;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My applications')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: StreamBuilder<CampusRows>(
          stream: campusStore
              .collection('projectApplications')
              .where('applicantId', isEqualTo: campusAuth.currentUser!.id)
              .limit(limit)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) {
              return const Center(child: Text('Unable to load applications.'));
            }
            if (!s.hasData) {
              return const CampusLoading();
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
              children: [
                if (s.data!.docs.isEmpty)
                  const Text('Your project applications will appear here.'),
                for (final a in s.data!.docs)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a['projectTitle'],
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          StatusPill(a['status']),
                          const SizedBox(height: 8),
                          Text(a['message']),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProjectDetail(id: a['projectId']),
                                  ),
                                ),
                                child: const Text('View project'),
                              ),
                              if (a['status'] == 'Pending')
                                TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => act('reviewProjectApplication', {
                                          'id': a.id,
                                          'decision': 'withdraw',
                                        }),
                                  child: const Text('Withdraw'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (s.data!.docs.length >= limit)
                  TextButton(
                    onPressed: () => setState(() => limit += 30),
                    child: const Text('Load more'),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class ProjectDiscussion extends StatefulWidget {
  const ProjectDiscussion({super.key, required this.id});
  final String id;
  @override
  State<ProjectDiscussion> createState() => _ProjectDiscussionState();
}

class _ProjectDiscussionState extends State<ProjectDiscussion>
    with ProjectActions {
  final input = TextEditingController();
  String? operationId;
  int limit = 30;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Team discussion')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: StreamBuilder<CampusRecord>(
          stream: campusStore.doc('projects/${widget.id}').snapshots(),
          builder: (context, p) {
            if (p.hasError ||
                p.hasData &&
                    (!p.data!.exists ||
                        !(p.data!.data()!['members'] as List).contains(
                          campusAuth.currentUser!.id,
                        ))) {
              return const Center(
                child: Text(
                  'This discussion is available only to the current project team.',
                ),
              );
            }
            if (!p.hasData) {
              return const CampusLoading();
            }
            final completed = p.data!.data()!['status'] == 'Completed';
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Private to the project owner and accepted team members.',
                  ),
                ),
                Expanded(
                  child: StreamBuilder<CampusRows>(
                    stream: campusStore
                        .collection('projects/${widget.id}/messages')
                        .orderBy('createdAt', descending: true)
                        .limit(limit)
                        .snapshots(),
                    builder: (context, s) {
                      if (s.hasError) {
                        return const Center(
                          child: Text('Unable to load the team discussion.'),
                        );
                      }
                      if (!s.hasData) {
                        return const CampusLoading();
                      }
                      final docs = s.data!.docs;
                      if (docs.isEmpty) {
                        return const Center(
                          child: Text('Start your team discussion.'),
                        );
                      }
                      return ListView(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        children: [
                          for (final m in docs)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${m['authorName']} · ${campusTime(m['createdAt'])}',
                                      style: const TextStyle(
                                        color: campusMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(m['content']),
                                  ],
                                ),
                              ),
                            ),
                          if (docs.length >= limit)
                            TextButton(
                              onPressed: () => setState(() => limit += 30),
                              child: const Text('Load older messages'),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  child: completed
                      ? const Text(
                          'Completed project — discussion is read-only.',
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: input,
                                enabled: !busy,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: 3000,
                                decoration: const InputDecoration(
                                  labelText: 'Message your team',
                                ),
                                onChanged: (_) => operationId = null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              tooltip: 'Send to team',
                              onPressed: busy
                                  ? null
                                  : () async {
                                      if (input.text.trim().isEmpty) return;
                                      operationId ??= campusStore
                                          .collection('projects')
                                          .doc()
                                          .id;
                                      if (await act('sendProjectMessage', {
                                            'id': widget.id,
                                            'content': input.text.trim(),
                                            'operationId': operationId,
                                          }) &&
                                          mounted) {
                                        input.clear();
                                        operationId = null;
                                      }
                                    },
                              icon: const Icon(Icons.send),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
