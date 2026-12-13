import '../design/journal_tokens.dart';

import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'ui_components.dart';

class AccountSettings extends StatefulWidget {
  const AccountSettings({
    super.key,
    required this.onLogout,
    required this.admin,
  });
  final VoidCallback onLogout;
  final bool admin;
  @override
  State<AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<AccountSettings> {
  late Future<dynamic> profile;
  bool busy = false;
  String? feedback;
  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    profile = widget.admin
        ? Future.value(<String, dynamic>{})
        : campusAction('personalProfile', {});
  }

  Future<void> execute(Future<String> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      final result = await task();
      if (mounted) {
        setState(() {
          feedback = result;
          load();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => feedback = e is CampusException
              ? e.message
              : 'Request failed. Check your details and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<Map<String, String>?> ask(
    String title,
    Map<String, String> fields, {
    bool passwords = false,
  }) => showDialog(
    context: context,
    builder: (_) =>
        AccountFieldsDialog(title: title, fields: fields, passwords: passwords),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings and privacy')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: FutureBuilder<dynamic>(
            future: profile,
            builder: (context, s) {
              if (s.hasError) {
                return TextButton(
                  onPressed: () => setState(load),
                  child: const Text('Settings unavailable. Retry'),
                );
              }
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = Map<String, dynamic>.from(s.data);
              final requests = (data['requests'] as List?) ?? [];
              final graduation = requests
                  .where((r) => r['kind'] == 'graduation')
                  .firstOrNull;
              return ListView(
                padding: const EdgeInsets.all(JournalTokens.sectionGap),
                children: [
                  if (!widget.admin) ...[
                    const SectionHeading('Profile visibility'),
                    const Text(
                      'Your email and CMS ID are private. Choose what other active members can see on your profile.',
                    ),
                    for (final e in {
                      'showBio': 'Share biography',
                      'showLinks': 'Share professional links',
                    }.entries)
                      SwitchListTile(
                        title: Text(e.value),
                        value: data[e.key] == true,
                        onChanged: busy
                            ? null
                            : (v) => execute(() async {
                                await campusAction('saveProfile', {
                                  'revision': data['revision'],
                                  e.key: v,
                                });
                                return 'Visibility updated.';
                              }),
                      ),
                    const Divider(),
                    const SectionHeading('Blocked accounts'),
                    StreamBuilder<CampusRows>(
                      stream: campusStore
                          .collection('conversations')
                          .where(
                            'participants',
                            arrayContains: campusAuth.currentUser!.id,
                          )
                          .snapshots(),
                      builder: (c, s) {
                        if (s.hasError) {
                          return const Text('Blocked accounts unavailable.');
                        }
                        if (!s.hasData) return const LinearProgressIndicator();
                        final uid = campusAuth.currentUser!.id;
                        final rows = s.data!.docs.where(
                          (d) => d.data()['blockedBy']?[uid] == true,
                        );
                        if (rows.isEmpty) {
                          return const Text('You have no blocked accounts.');
                        }
                        return Column(
                          children: [
                            for (final r in rows)
                              ListTile(
                                title: Text(
                                  r.data()['names']?[(r.data()['participants']
                                              as List)
                                          .firstWhere((id) => id != uid)] ??
                                      'Campus member',
                                ),
                                trailing: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => execute(() async {
                                          await campusAction(
                                            'setConversationBlock',
                                            {'id': r.id, 'blocked': false},
                                          );
                                          return 'Account unblocked.';
                                        }),
                                  child: const Text('Unblock'),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                  const Divider(),
                  const SectionHeading('Account security'),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Change password'),
                    onTap: busy
                        ? null
                        : () async {
                            final f = await ask('Change password', {
                              'Current password': '',
                              'New password': '',
                              'Confirm password': '',
                            }, passwords: true);
                            if (f == null || !mounted) return;
                            await execute(() async {
                              await changeCampusPassword(
                                f['Current password']!,
                                f['New password']!,
                              );
                              return 'Password changed.';
                            });
                          },
                  ),
                  if (data['category'] == 'Student')
                    ListTile(
                      title: const Text('Graduation review'),
                      subtitle: Text(
                        graduation == null
                            ? 'Request a review with your personal email.'
                            : graduation['state'] == 'Approved'
                            ? 'Review approved. Verify both mailboxes.'
                            : 'Waiting for an administrator to review your request.',
                      ),
                      onTap: busy
                          ? null
                          : () async {
                              if (graduation == null) {
                                final f = await ask(
                                  'Request graduation review',
                                  {'Personal email': ''},
                                );
                                if (f != null && mounted) {
                                  await execute(() async {
                                    await campusAction('requestAccountReview', {
                                      'kind': 'graduation',
                                      'email': f['Personal email'],
                                    });
                                    return 'Graduation review requested.';
                                  });
                                }
                              } else if (graduation['state'] == 'Approved') {
                                final old = campusAuth.currentUser!.email!,
                                    next =
                                        graduation['personal_email'] as String;
                                await execute(() async {
                                  await campusAuth.updateUser(
                                    UserAttributes(email: next),
                                  );
                                  return 'Check both mailboxes for your confirmation codes.';
                                });
                                if (!mounted ||
                                    feedback !=
                                        'Check both mailboxes for your confirmation codes.') {
                                  return;
                                }
                                await confirmGraduation(old, next);
                              }
                            },
                    ),
                  if (graduation?['state'] == 'Approved')
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => confirmGraduation(
                              campusAuth.currentUser!.email!,
                              graduation['personal_email'],
                            ),
                      child: const Text('Enter email change codes'),
                    ),
                  if (!widget.admin)
                    ListTile(
                      title: const Text('Request account deletion'),
                      subtitle: Text(
                        requests.any((r) => r['kind'] == 'deletion')
                            ? 'Your request is pending review.'
                            : 'Campus administration reviews deletion and retention.',
                      ),
                      onTap:
                          busy || requests.any((r) => r['kind'] == 'deletion')
                          ? null
                          : () async {
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text(
                                    'Request account deletion?',
                                  ),
                                  content: const Text(
                                    'This records a request for review. Your account and shared work remain available during review.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Submit request'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true && mounted) {
                                await execute(() async {
                                  await campusAction('requestAccountReview', {
                                    'kind': 'deletion',
                                  });
                                  return 'Deletion request received.';
                                });
                              }
                            },
                    ),
                  if (busy) const LinearProgressIndicator(),
                  if (feedback != null)
                    Semantics(liveRegion: true, child: CampusNotice(feedback!)),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Log out'),
                    onTap: busy ? null : widget.onLogout,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
  Future<void> confirmGraduation(String old, String next) async {
    final f = await ask('Confirm your email change', {
      'University mailbox code': '',
      'Personal mailbox code': '',
    });
    if (f == null || !mounted) return;
    await execute(() async {
      await campusAuth.verifyOTP(
        type: OtpType.emailChange,
        email: old,
        token: f['University mailbox code']!,
      );
      await campusAuth.verifyOTP(
        type: OtpType.emailChange,
        email: next,
        token: f['Personal mailbox code']!,
      );
      return 'Email change confirmed. Sign in again.';
    });
  }
}

class AccountFieldsDialog extends StatefulWidget {
  const AccountFieldsDialog({
    super.key,
    required this.title,
    required this.fields,
    this.passwords = false,
  });
  final String title;
  final Map<String, String> fields;
  final bool passwords;
  @override
  State<AccountFieldsDialog> createState() => _AccountFieldsDialogState();
}

class _AccountFieldsDialogState extends State<AccountFieldsDialog> {
  final form = GlobalKey<FormState>();
  final values = <String, String>{};
  bool show = false;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in widget.fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  initialValue: e.value,
                  decoration: InputDecoration(labelText: e.key),
                  obscureText: widget.passwords && !show,
                  autocorrect: false,
                  enableSuggestions: !widget.passwords,
                  onChanged: (v) => values[e.key] = v,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'This field is required.';
                    }
                    if (e.key == 'New password' && v.length < 8) {
                      return 'Use at least eight characters.';
                    }
                    if (e.key == 'Confirm password' &&
                        v != values['New password']) {
                      return 'Passwords must match.';
                    }
                    if (e.key.endsWith('code') &&
                        !RegExp(r'^\d{6}$').hasMatch(v)) {
                      return 'Enter six digits.';
                    }
                    return null;
                  },
                ),
              ),
            if (widget.passwords)
              CheckboxListTile(
                value: show,
                onChanged: (v) => setState(() => show = v!),
                title: const Text('Show passwords'),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, {...widget.fields, ...values});
          }
        },
        child: const Text('Continue'),
      ),
    ],
  );
}
