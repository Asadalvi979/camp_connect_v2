import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../backend/academic_catalog.dart';
import '../backend/campus_backend.dart';
import '../design/journal_tokens.dart';
import '../local/draft_editor.dart';
import '../local/store.dart';
import 'academic_document.dart';
import 'academic_selectors.dart';
import 'ui_components.dart';
import 'resource_presentation.dart' show documentSize;

class ResourceEditor extends StatefulWidget {
  const ResourceEditor({
    super.key,
    this.id,
    this.data,
    this.localDraftId,
    this.offline = false,
  });
  final String? id, localDraftId;
  final Fields? data;
  final bool offline;
  @override
  State<ResourceEditor> createState() => _ResourceEditorState();
}

class _ResourceEditorState extends State<ResourceEditor> {
  final form = GlobalKey<FormState>(),
      title = TextEditingController(),
      description = TextEditingController(),
      year = TextEditingController();
  DraftEditor? draft;
  AcademicSelection selection = const AcademicSelection();
  CatalogItem? category;
  bool consent = false, busy = false;
  String? fileError;
  String? filename, format, digest, keepVersion, editId, notice;
  int? size, revision;
  Uint8List? bytes;
  @override
  void initState() {
    super.initState();
    load();
  }

  Fields item(CatalogItem i) => {
    'id': i.id.value,
    'kind': i.kind.name,
    'name': i.name,
    'parentId': i.parent?.value,
    'ordinal': i.ordinal,
    'courseId': i.course?.value,
  };
  Future<void> load() async {
    try {
      final editor = await DraftEditor.open(
        'resource',
        widget.localDraftId ?? 'resource-${widget.id ?? 'new'}',
      );
      if (!mounted) {
        editor.dispose();
        return;
      }
      final row = widget.data ?? {}, saved = editor.data?.fields;
      final data = saved ?? row;
      title.text = data['title'] ?? '';
      description.text = data['description'] ?? '';
      year.text = data['academicSession'] ?? '';
      editId = data['editId'] ?? widget.id;
      revision = data['expectedRevision'] ?? row['revision'] ?? 0;
      final labels =
          saved?['selection'] ??
          [
            for (final pair in [
              ('department', 'department'),
              ('program', 'program'),
              ('semester', 'semester'),
              ('offering', 'course'),
            ])
              if (row['${pair.$1}Id'] != null)
                {
                  'id': row['${pair.$1}Id'],
                  'kind': pair.$1,
                  'name': '${row[pair.$2] ?? ''}',
                },
          ];
      selection = AcademicSelection.recorded(labels);
      final c =
          saved?['category'] ??
          (row['categoryId'] == null
              ? null
              : {
                  'id': row['categoryId'],
                  'kind': 'category',
                  'name': row['type'],
                });
      if (c != null) category = CatalogItem.fromJson(Fields.from(c));
      consent = saved?['sharingConfirmed'] == true;
      keepVersion = saved == null ? row['version'] : saved['keepVersion'];
      filename =
          saved?['filename'] ??
          (keepVersion == null ? null : documentName(row));
      format = data['format'];
      size = saved?['size'] ?? row['bytes'];
      digest = saved?['digest'] ?? row['sha256'];
      if (saved != null && keepVersion == null) {
        bytes = (await editor.account.photos(editor.id)).firstOrNull;
      }
      if (!mounted) {
        editor.dispose();
        return;
      }
      setState(() => draft = editor);
    } catch (e) {
      if (mounted) setState(() => notice = localFailure(e).message);
    }
  }

  Fields fields() => {
    'title': title.text,
    'description': description.text,
    'academicSession': year.text,
    'selection': [
      for (final i in [
        selection.department,
        selection.program,
        selection.semester,
        selection.offering,
      ])
        if (i != null) item(i),
    ],
    if (category != null) 'category': item(category!),
    'sharingConfirmed': consent,
    'filename': filename,
    'format': format,
    'size': size,
    'digest': digest,
    'keepVersion': keepVersion,
    if (editId != null) 'editId': editId,
    if (editId != null) 'expectedRevision': revision,
  };
  void save() {
    draft?.change(fields(), bytes == null ? [] : [bytes!]);
  }

  Future<void> choose() async {
    try {
      final result = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: 'Academic documents',
            extensions: documentMime.keys.toList(),
            mimeTypes: documentMime.values.toList(),
            uniformTypeIdentifiers: [
              'com.adobe.pdf',
              'org.openxmlformats.wordprocessingml.document',
              'org.openxmlformats.presentationml.presentation',
              'org.openxmlformats.spreadsheetml.sheet',
            ],
          ),
        ],
      );
      if (result == null || !mounted) return;
      final length = await result.length(),
          ext = academicFormat(result.name, length);
      if (ext == null) {
        throw FormatException(
          length > academicMaxBytes
              ? 'File is too large. Choose a document that is 10 MB or smaller.'
              : 'Choose a nonempty PDF, DOCX, PPTX or XLSX file.',
        );
      }
      final selected = await result.readAsBytes();
      if (selected.length != length) {
        throw const FormatException(
          'The selected file changed. Choose it again.',
        );
      }
      if (!mounted) return;
      setState(() {
        bytes = selected;
        filename = result.name;
        format = ext;
        size = length;
        digest = checksum(selected);
        keepVersion = null;
        fileError = null;
        notice = null;
      });
      save();
    } catch (e) {
      if (mounted) {
        setState(
          () => fileError = e is FormatException
              ? e.message
              : 'File selection failed. Try again.',
        );
      }
    }
  }

  String? get missingField {
    if (title.text.trim().isEmpty) return 'Enter a resource title.';
    if (description.text.trim().isEmpty) return 'Add a description.';
    if (category == null) return 'Choose a resource category.';
    if (selection.department == null) return 'Choose a department.';
    if (selection.program == null) return 'Choose a degree program.';
    if (selection.semester == null) return 'Choose a semester.';
    if (selection.offering == null) return 'Choose a subject or course.';
    if (bytes == null && keepVersion == null) {
      return 'Choose the document to share.';
    }
    if (!consent) {
      return 'Confirm that you have permission to share this document.';
    }
    return null;
  }

  Future<void> submit() async {
    final editor = draft!;
    if (!form.currentState!.validate() || missingField != null) {
      setState(
        () => notice = 'Complete the academic fields, choose a file and confirm permission to share.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Review resource'),
        content: SingleChildScrollView(
          child: Text(
            [
              title.text,
              description.text,
              category?.name,
              selection.department?.name,
              selection.program?.name,
              selection.semester?.name,
              selection.offering?.name,
              filename,
              '$size bytes',
            ].whereType<String>().join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Publish resource'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      busy = true;
      notice = null;
    });
    try {
      await editor.submit(
        (_) => {
          'title': title.text.trim(),
          'description': description.text.trim(),
          'academicSession': year.text.trim(),
          ...selection.ids,
          'offeringId': selection.offering!.id.value,
          'categoryId': category!.id.value,
          'sharingConfirmed': consent,
          'format': format,
          'size': size,
          'digest': digest,
          if (keepVersion != null) 'keepVersion': keepVersion,
          if (editId != null) 'editId': editId,
          if (editId != null) 'expectedRevision': revision,
        },
        prepare: (operation) async {
          if (keepVersion != null) return;
          editor.guard();
          final file = bytes;
          if (file == null) {
            throw const CampusException(
              'invalid-argument',
              'Select the document again.',
            );
          }
          setState(() => notice = 'Uploading document…');
          final ticket = await campusAction('beginAcademicUpload', {
            'operation': operation,
            'format': format,
            'size': file.length,
            'digest': checksum(file),
          });
          editor.guard();
          if (ticket['stage'] != null) {
            await campusClient.storage
                .from('academic-files')
                .uploadBinary(
                  ticket['stage'],
                  file,
                  fileOptions: FileOptions(
                    contentType: documentMime[format],
                    upsert: false,
                  ),
                );
          }
          editor.guard();
          if (mounted) setState(() => notice = 'Validating document…');
          final checked = await campusAction('validateAcademicUpload', {
            'operation': operation,
          });
          if (checked['validated'] != true) {
            throw const CampusException(
              'invalid-argument',
              'File validation failed. Replace the file and retry.',
            );
          }
          if (mounted) {
            setState(() => notice = 'Document validated. Publishing…');
          }
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Resource published.')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => notice = e is CampusException
              ? e.message
              : 'Publication unconfirmed. Check the receipt before retrying.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    draft?.dispose();
    title.dispose();
    description.dispose();
    year.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = draft;
    Widget input(
      String label,
      TextEditingController c,
      int limit, {
      bool multi = false,
      bool required = true,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: c,
        enabled: !busy,
        maxLength: limit,
        minLines: multi ? 3 : 1,
        maxLines: multi ? 6 : 1,
        decoration: InputDecoration(labelText: label),
        validator: (v) => required && (v ?? '').trim().isEmpty
            ? 'Enter ${label.toLowerCase()}.'
            : null,
        onChanged: (_) {
          save();
          setState(() {});
        },
      ),
    );
    Widget heading(String value) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      child: Semantics(
        header: true,
        child: Text(value, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
    return DraftExitGuard(
      editor: editor,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(editId == null ? 'Share a resource' : 'Edit resource'),
        ),
        body: editor == null
            ? Center(
                child: notice == null
                    ? const CircularProgressIndicator()
                    : Text(notice!),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: JournalTokens.readingWidth,
                  ),
                  child: Form(
                    key: form,
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        heading('Resource details'),
                        input('Resource title', title, 120),
                        input('Description', description, 1200, multi: true),
                        CatalogPicker(
                          kind: CatalogKind.category,
                          domain: 'resource',
                          selected: category,
                          enabled: !busy && !widget.offline,
                          onChanged: (v) {
                            setState(() => category = v);
                            save();
                          },
                        ),
                        heading('Academic information'),
                        AcademicSelectors(
                          resourceLayout: true,
                          value: selection,
                          withCourse: true,
                          enabled: !busy && !widget.offline,
                          onChanged: (v) {
                            setState(() => selection = v);
                            save();
                          },
                        ),
                        input(
                          'Academic year (optional)',
                          year,
                          30,
                          required: false,
                        ),
                        heading('Resource file'),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: JournalTokens.surface,
                            border: Border.all(
                              color: fileError == null
                                  ? JournalTokens.outline
                                  : JournalTokens.error,
                            ),
                            borderRadius: BorderRadius.circular(
                              JournalTokens.radius,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.upload_file_outlined),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      filename ?? 'Choose a document',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                filename == null
                                    ? 'PDF, DOCX, PPTX or XLSX · Up to 10 MB'
                                    : [
                                        if (keepVersion == null)
                                          'Selected on this device'
                                        else
                                          'Current document',
                                        if (size != null) documentSize(size!),
                                      ].join(' · '),
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: busy ? null : choose,
                                    icon: const Icon(Icons.folder_open),
                                    label: Text(
                                      filename == null
                                          ? 'Choose file'
                                          : 'Replace file',
                                    ),
                                  ),
                                  if (filename != null)
                                    TextButton(
                                      onPressed: busy
                                          ? null
                                          : () {
                                              setState(() {
                                                bytes = null;
                                                filename = null;
                                                keepVersion = null;
                                                size = null;
                                                format = null;
                                                digest = null;
                                                fileError = null;
                                                notice = null;
                                              });
                                              save();
                                            },
                                      child: const Text('Remove file'),
                                    ),
                                ],
                              ),
                              if (fileError != null)
                                Semantics(
                                  liveRegion: true,
                                  child: CampusNotice(
                                    fileError!,
                                    tone: NoticeTone.error,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        heading('Sharing permission'),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'I have permission to share this file with campus members.',
                          ),
                          value: consent,
                          onChanged: busy
                              ? null
                              : (v) {
                                  setState(() => consent = v == true);
                                  save();
                                },
                        ),
                        if (busy) const LinearProgressIndicator(),
                        if (notice != null)
                          Semantics(
                            liveRegion: true,
                            child: CampusNotice(
                              notice!,
                              tone: notice!.startsWith('File validation failed')
                                  ? NoticeTone.error
                                  : NoticeTone.info,
                            ),
                          ),
                        if (missingField != null && !editor.unconfirmed)
                          Text(missingField!),
                        SafeArea(
                          top: false,
                          child: DraftControls(
                            editor,
                            close: () => Navigator.pop(context),
                            disabled: busy,
                            offline: widget.offline,
                            primaryAction: FilledButton(
                              onPressed:
                                  busy || widget.offline || missingField != null
                                  ? null
                                  : submit,
                              child: const Text('Review and publish'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
