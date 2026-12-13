import 'dart:convert';

import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'account_settings.dart';
import 'ui_components.dart';

const _fixture =
    'CampConnect development fixture v1\nNo personal or institutional documents.\n';

class VerificationCase extends StatefulWidget {
  const VerificationCase({
    super.key,
    required this.uid,
    required this.revision,
    required this.reviewer,
  });
  final String uid;
  final int revision;
  final bool reviewer;
  @override
  State<VerificationCase> createState() => _VerificationCaseState();
}

class _VerificationCaseState extends State<VerificationCase> {
  late Future<dynamic> detail;
  bool busy = false;
  String? feedback;
  void load() {
    detail = campusAction('reviewDetail', {'uid': widget.uid});
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(VerificationCase old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid || old.revision != widget.revision) {
      load();
      feedback = null;
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await action();
      if (mounted) setState(load);
    } catch (e) {
      if (mounted) {
        setState(
          () => feedback = e is CampusException
              ? e.message
              : 'Could not access this case. Refresh and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: detail,
    builder: (context, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: () => setState(load),
          child: const Text('Case details unavailable. Retry'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      final d = s.data, path = d['evidence'];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d['instructions'] != '') CampusNotice(d['instructions']),
          if (d['fixtureRequested'] == true && !widget.reviewer)
            TextButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await campusAction('saveIdentityFile', {
                        'kind': 'evidence',
                        'content': _fixture,
                        'revision': widget.revision,
                        'previous': path,
                      });
                    }),
              child: Text(
                path == null
                    ? 'Attach synthetic evidence'
                    : 'Replace synthetic evidence',
              ),
            ),
          if (path != null)
            TextButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      final bytes = await loadIdentityFile(path);
                      if (context.mounted) {
                        await showDialog<void>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Private verification evidence'),
                            content: Text(utf8.decode(bytes)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      }
                    }),
              child: const Text('View private evidence'),
            ),
          ExpansionTile(
            title: const Text('Review history'),
            children: [
              for (final h in d['history'])
                ListTile(
                  title: Text(h['to_status']),
                  subtitle: Text(
                    '${h['action']} · ${h['happened_at']}'.split('.').first,
                  ),
                ),
            ],
          ),
          if (busy) const LinearProgressIndicator(),
          if (feedback != null) CampusNotice(feedback!),
        ],
      );
    },
  );
}

Future<Map<String, dynamic>?> requestCorrections(BuildContext context) async {
  final fields = <String>{};
  bool fixture = false;
  final chosen = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: const Text('Select corrections'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in {
                'degree': 'Degree program',
                'graduationYear': 'Graduation year',
              }.entries)
                CheckboxListTile(
                  value: fields.contains(e.key),
                  title: Text(e.value),
                  onChanged: (v) => set(() {
                    if (v == true) {
                      fields.add(e.key);
                    } else {
                      fields.remove(e.key);
                    }
                  }),
                ),
              CheckboxListTile(
                value: fixture,
                title: const Text('Request synthetic evidence'),
                subtitle: const Text(
                  'Development fixture only. Real documents require an approved policy.',
                ),
                onChanged: (v) => set(() => fixture = v == true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: fields.isEmpty ? null : () => Navigator.pop(c, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    ),
  );
  if (chosen != true || !context.mounted) return null;
  final result = await showDialog<Map<String, String>>(
    context: context,
    builder: (_) => const AccountFieldsDialog(
      title: 'Request information',
      fields: {'Reason': '', 'Applicant instructions': ''},
    ),
  );
  if (result == null) return null;
  return {
    'fields': fields.toList(),
    'requestFixture': fixture,
    'reason': result['Reason'],
    'instructions': result['Applicant instructions'],
  };
}

class GraduationReviews extends StatefulWidget {
  const GraduationReviews({super.key});
  @override
  State<GraduationReviews> createState() => _GraduationReviewsState();
}

class _GraduationReviewsState extends State<GraduationReviews> {
  late Future<dynamic> queue;
  bool busy = false;
  String? message;
  void load() {
    queue = campusAction('graduationQueue', {});
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: queue,
    builder: (c, s) {
      if (s.hasError) {
        return TextButton(
          onPressed: () => setState(load),
          child: const Text('Graduation reviews unavailable. Retry'),
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      return Column(
        children: [
          for (final r in s.data['requests'])
            ListTile(
              title: Text(r['name'] ?? 'Student'),
              subtitle: const Text('Student graduation review'),
              trailing: TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final f = await showDialog<Map<String, String>>(
                          context: c,
                          builder: (_) => const AccountFieldsDialog(
                            title: 'Approve graduation review',
                            fields: {
                              'Verification reference': '',
                              'Graduation year': '',
                            },
                          ),
                        );
                        if (f == null || !mounted) return;
                        setState(() => busy = true);
                        try {
                          await campusAction('reviewGraduation', {
                            'id': r['id'],
                            'reference': f['Verification reference'],
                            'year': f['Graduation year'],
                          });
                          if (mounted) setState(load);
                        } catch (_) {
                          if (mounted) {
                            setState(
                              () => message =
                                  'Review unavailable. Refresh and try again.',
                            );
                          }
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                child: const Text('Review'),
              ),
            ),
          if (message != null) CampusNotice(message!),
        ],
      );
    },
  );
}
