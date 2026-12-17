import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/campus_backend.dart';
import '../local/draft_editor.dart';
import '../local/store.dart';
import 'academic_selectors.dart';
import 'ui_components.dart';

Future<String?> openMentorshipForm(
  BuildContext context,
  Fields mentor, {
  bool offline = false,
}) async {
  final session = campusReadSession;
  final messenger = ScaffoldMessenger.of(context);
  final sent = await Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (_) => MentorshipRequestForm(mentor: mentor, offline: offline),
    ),
  );
  if (sent != null && messenger.mounted && session == campusReadSession) {
    refreshCampusData();
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Request sent. You can follow its progress in My mentorships.',
        ),
      ),
    );
    return sent;
  }
  return null;
}

class MentorshipRequestForm extends StatefulWidget {
  const MentorshipRequestForm({
    super.key,
    required this.mentor,
    this.offline = false,
  });
  final Fields mentor;
  final bool offline;
  @override
  State<MentorshipRequestForm> createState() => _MentorshipRequestFormState();
}

class _MentorshipRequestFormState extends State<MentorshipRequestForm> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController(),
      purpose = TextEditingController(),
      guidance = TextEditingController();
  CatalogItem? category;
  DraftEditor? draft;
  bool busy = false;
  bool showValidation = false;
  String? error;
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final editor = await DraftEditor.open(
        'mentorship',
        "mentorship-${widget.mentor['id']}",
      );
      if (!mounted) {
        editor.dispose();
        return;
      }
      final d = editor.data?.fields ?? {};
      subject.text = d['subject'] ?? '';
      purpose.text = d['purpose'] ?? '';
      guidance.text = d['guidance'] ?? '';
      if (d['categoryId'] != null) {
        category = CatalogItem.fromJson({
          'id': d['categoryId'],
          'kind': 'category',
          'name': d['categoryName'],
        });
      }
      setState(() => draft = editor);
    } catch (e) {
      if (mounted) setState(() => error = localFailure(e).message);
    }
  }

  Fields fields() => {
    'mentorId': widget.mentor['id'],
    'mentorName': widget.mentor['name'],
    'subject': subject.text,
    'purpose': purpose.text,
    'guidance': guidance.text,
    if (category != null) 'categoryId': category!.id.value,
    if (category != null) 'categoryName': category!.name,
  };
  void change() => draft?.change(fields());
  Future<void> send() async {
    final editor = draft;
    if (editor == null || busy) return;
    if (!editor.unconfirmed && !form.currentState!.validate()) {
      setState(() => showValidation = true);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!editor.unconfirmed) change();
      await editor.submit((_) {
        final payload = fields()
          ..remove('categoryName')
          ..remove('mentorName');
        return payload;
      });
      if (mounted) Navigator.pop(context, editor.confirmedId);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : localFailure(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    subject.dispose();
    purpose.dispose();
    guidance.dispose();
    draft?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = busy || draft == null || draft!.unconfirmed;
    return DraftExitGuard(
      editor: draft,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Request mentorship')),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: form,
              autovalidateMode: showValidation
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Your request to ${widget.mentor['name']}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Describe what you want to work on and the guidance you need. All fields are required.',
                  ),
                  const SizedBox(height: 20),
                  CatalogPicker(
                    kind: CatalogKind.category,
                    domain: 'mentorship',
                    label: 'Mentorship category',
                    enabled: !locked && !widget.offline,
                    selected: category,
                    onChanged: (v) {
                      setState(() => category = v);
                      change();
                    },
                  ),
                  for (final (input, label, hint, max) in [
                    (
                      subject,
                      'Subject',
                      'Preparing for my first internship',
                      200,
                    ),
                    (purpose, 'Purpose', 'What are you working toward?', 2000),
                    (
                      guidance,
                      'Expected guidance',
                      'What would you like help with?',
                      2000,
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: input,
                        enabled: !locked,
                        maxLength: max,
                        minLines: input == subject ? 1 : 3,
                        maxLines: input == subject ? 1 : 6,
                        decoration: InputDecoration(
                          labelText: label,
                          hintText: hint,
                        ),
                        onChanged: (_) => change(),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Enter ${label.toLowerCase()}.'
                            : v!.trim().length > max
                            ? 'Use at most $max characters.'
                            : null,
                      ),
                    ),
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: CampusNotice(
                        error!,
                        tone: error == 'Draft saved on this device.'
                            ? NoticeTone.success
                            : NoticeTone.error,
                      ),
                    ),
                  if (busy || draft == null && error == null)
                    const LinearProgressIndicator(),
                  if (widget.offline)
                    const Text('Editing a local draft. Reconnect to submit.'),
                  if (!widget.offline)
                    FilledButton(
                      onPressed: busy || draft == null ? null : send,
                      child: Text(
                        draft?.unconfirmed == true
                            ? 'Check original submission'
                            : 'Send request',
                      ),
                    ),
                  if (draft != null && !locked)
                    TextButton(
                      onPressed: () async {
                        try {
                          change();
                          await draft!.flush();
                          if (mounted) {
                            setState(
                              () => error = 'Draft saved on this device.',
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() => error = localFailure(e).message);
                          }
                        }
                      },
                      child: const Text('Save draft'),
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
