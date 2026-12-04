import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui_components.dart';

String sessionTime(BuildContext context, DateTime time) =>
    '${MaterialLocalizations.of(context).formatMediumDate(time)}, ${time.year} · ${TimeOfDay.fromDateTime(time).format(context)} (UTC${time.timeZoneOffset.isNegative ? '-' : '+'}${time.timeZoneOffset.inMinutes.abs() ~/ 60}:${(time.timeZoneOffset.inMinutes.abs() % 60).toString().padLeft(2, '0')})';

class MentorshipSessionsPage extends StatefulWidget {
  const MentorshipSessionsPage({
    super.key,
    required this.mentorshipId,
    required this.peerName,
  });
  final String mentorshipId, peerName;
  @override
  State<MentorshipSessionsPage> createState() => _MentorshipSessionsPageState();
}

class _MentorshipSessionsPageState extends State<MentorshipSessionsPage> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  Timer? clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clock?.cancel();
    super.dispose();
  }

  bool busy = false;
  String? error;
  String filter = 'Upcoming';
  DocumentReference<Map<String, dynamic>> get ref => FirebaseFirestore.instance
      .collection('mentorshipRequests')
      .doc(widget.mentorshipId);
  Future<void> edit([DocumentSnapshot<Map<String, dynamic>>? doc]) async {
    await showDialog<bool>(
      context: context,
      builder: (_) => _SessionEditor(
        mentorshipId: widget.mentorshipId,
        id: doc?.id ?? ref.collection('sessions').doc().id,
        data: doc?.data(),
      ),
    );
  }

  Future<void> respond(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String action,
  ) async {
    final notes = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          {
            'confirm': 'Confirm this session?',
            'decline': 'Decline this proposal?',
            'cancel': 'Cancel this session?',
            'complete': 'Complete session',
          }[action]!,
        ),
        content: SingleChildScrollView(
          child: action == 'complete'
              ? TextField(
                  controller: notes,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Shared completion notes',
                    hintText: 'What did you cover? What are the next steps?',
                  ),
                )
              : Text(
                  action == 'confirm'
                      ? sessionTime(
                          context,
                          (doc.data()!['startsAt'] as Timestamp).toDate(),
                        )
                      : 'The other participant will be notified.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    final noteText = notes.text.trim();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    notes.dispose();
    if (confirmed != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseFunctions.instance
          .httpsCallable('respondMentorshipSession')
          .call({
            'mentorshipId': widget.mentorshipId,
            'id': doc.id,
            'version': doc.data()!['version'],
            'action': action,
            'notes': noteText,
          });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseException
              ? e.message
              : 'Unable to update the session. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mentorship sessions')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: ref.snapshots(),
          builder: (context, parent) {
            if (parent.hasError) {
              return const CampusNotice(
                'This mentorship is unavailable.',
                tone: NoticeTone.error,
              );
            }
            if (!parent.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final mentorship = parent.data!.data();
            if (mentorship == null) {
              return const CampusNotice(
                'This mentorship is no longer available.',
              );
            }
            final active = mentorship['status'] == 'Accepted',
                isMentor = mentorship['mentorId'] == uid;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                SectionHeading(
                  'Time to grow, together',
                  subtitle:
                      'Sessions with ${widget.peerName}. Times are shown in your device’s local time zone.',
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: active && !busy ? () => edit() : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Propose session'),
                    ),
                    for (final value in ['Upcoming', 'History'])
                      ChoiceChip(
                        label: Text(value),
                        selected: filter == value,
                        onSelected: (_) => setState(() => filter = value),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!active)
                  const CampusNotice(
                    'This mentorship is complete. Session history remains available.',
                  ),
                if (busy) const LinearProgressIndicator(),
                if (error != null) CampusNotice(error!, tone: NoticeTone.error),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: ref
                      .collection('sessions')
                      .orderBy('startsAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const CampusNotice(
                        'Sessions could not load. Check your connection and try again.',
                        tone: NoticeTone.error,
                      );
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    final docs = snapshot.data!.docs
                        .where(
                          (d) => filter == 'Upcoming'
                              ? ['Proposed', 'Confirmed'].contains(d['status'])
                              : ![
                                  'Proposed',
                                  'Confirmed',
                                ].contains(d['status']),
                        )
                        .toList();
                    if (filter == 'Upcoming') {
                      docs.sort(
                        (a, b) => (a['startsAt'] as Timestamp).compareTo(
                          b['startsAt'] as Timestamp,
                        ),
                      );
                    }
                    if (docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: CampusNotice(
                          filter == 'Upcoming'
                              ? 'No upcoming sessions. Propose a time and agree on your goals.'
                              : 'Completed, declined and cancelled sessions will appear here.',
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final doc in docs)
                          Builder(
                            builder: (context) {
                              final d = doc.data(),
                                  start = (d['startsAt'] as Timestamp).toDate();
                              final unresolved = [
                                'Proposed',
                                'Confirmed',
                              ].contains(d['status']);
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          StatusPill(d['status']),
                                          StatusPill(d['mode']),
                                          StatusPill(
                                            '${d['durationMinutes']} min',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        d['title'],
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        sessionTime(context, start),
                                        style: const TextStyle(
                                          color: campusTeal,
                                        ),
                                      ),
                                      if (unresolved &&
                                          start.isBefore(DateTime.now()))
                                        const Padding(
                                          padding: EdgeInsets.only(top: 8),
                                          child: Text(
                                            'Scheduled time has passed. Update or resolve this session.',
                                            style: TextStyle(
                                              color: campusMuted,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Session goals',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(d['goals']),
                                      if (d['mode'] == 'On campus') ...[
                                        const SizedBox(height: 12),
                                        Text('Location: ${d['location']}'),
                                      ],
                                      if ((d['meetingUrl'] ?? '').isNotEmpty)
                                        TextButton.icon(
                                          onPressed: () async {
                                            try {
                                              final uri = Uri.parse(
                                                d['meetingUrl'],
                                              );
                                              if (uri.scheme != 'https' ||
                                                  !await launchUrl(
                                                    uri,
                                                    mode: LaunchMode
                                                        .externalApplication,
                                                  )) {
                                                throw Exception();
                                              }
                                            } catch (_) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'Unable to open the meeting link.',
                                                        ),
                                                      ),
                                                    );
                                              }
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.open_in_new,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Open meeting link',
                                          ),
                                        ),
                                      if (d['status'] == 'Proposed')
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: Text(
                                            d['proposedBy'] == uid
                                                ? 'Waiting for the other participant to confirm.'
                                                : 'Review this proposal and confirm or suggest another time.',
                                            style: const TextStyle(
                                              color: campusMuted,
                                            ),
                                          ),
                                        ),
                                      if ((d['notes'] ?? '').isNotEmpty) ...[
                                        const Divider(height: 28),
                                        Text(
                                          'Completion notes',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(d['notes']),
                                      ],
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          if (active &&
                                              d['status'] == 'Proposed' &&
                                              d['proposedBy'] != uid) ...[
                                            FilledButton(
                                              onPressed:
                                                  busy ||
                                                      start.isBefore(
                                                        DateTime.now(),
                                                      )
                                                  ? null
                                                  : () =>
                                                        respond(doc, 'confirm'),
                                              child: const Text(
                                                'Confirm session',
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: busy
                                                  ? null
                                                  : () =>
                                                        respond(doc, 'decline'),
                                              child: const Text('Decline'),
                                            ),
                                          ],
                                          if (active && unresolved)
                                            OutlinedButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => edit(doc),
                                              child: const Text('Reschedule'),
                                            ),
                                          if (unresolved)
                                            TextButton(
                                              onPressed: busy
                                                  ? null
                                                  : () =>
                                                        respond(doc, 'cancel'),
                                              child: const Text(
                                                'Cancel session',
                                              ),
                                            ),
                                          if (active &&
                                              isMentor &&
                                              d['status'] == 'Confirmed' &&
                                              !start.isAfter(DateTime.now()))
                                            FilledButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => respond(
                                                      doc,
                                                      'complete',
                                                    ),
                                              child: const Text(
                                                'Complete session',
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _SessionEditor extends StatefulWidget {
  const _SessionEditor({
    required this.mentorshipId,
    required this.id,
    this.data,
  });
  final String mentorshipId, id;
  final Map<String, dynamic>? data;
  @override
  State<_SessionEditor> createState() => _SessionEditorState();
}

class _SessionEditorState extends State<_SessionEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.data?['title'] ?? '');
  late final goals = TextEditingController(text: widget.data?['goals'] ?? '');
  late final location = TextEditingController(
    text: widget.data?['location'] ?? '',
  );
  late final link = TextEditingController(
    text: widget.data?['meetingUrl'] ?? '',
  );
  late DateTime start =
      (widget.data?['startsAt'] as Timestamp?)?.toDate() ??
      DateTime.now().add(const Duration(days: 1));
  late int duration = widget.data?['durationMinutes'] ?? 30;
  late String mode = widget.data?['mode'] ?? 'Online';
  bool busy = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    goals.dispose();
    location.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final now = DateTime.now(),
        last = DateTime.now().add(const Duration(days: 365));
    final initial = start.isBefore(now)
        ? now
        : start.isAfter(last)
        ? last
        : start;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: last,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time != null && mounted) {
      setState(
        () => start = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    if (!start.isAfter(DateTime.now())) {
      setState(() => error = 'Choose a future session time.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseFunctions.instance
          .httpsCallable('proposeMentorshipSession')
          .call({
            'mentorshipId': widget.mentorshipId,
            'id': widget.id,
            'version': widget.data?['version'] ?? 0,
            'title': title.text.trim(),
            'goals': goals.text.trim(),
            'startsAt': start.toUtc().toIso8601String(),
            'durationMinutes': duration,
            'mode': mode,
            'location': location.text.trim(),
            'meetingUrl': link.text.trim(),
          });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is FirebaseException
              ? e.message
              : 'Unable to propose a session. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      constraints: const BoxConstraints(maxWidth: 640),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.data == null
                    ? 'Propose a session'
                    : 'Reschedule session',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                widget.data == null
                    ? 'Suggest a time and goal. The other participant must confirm.'
                    : 'This replaces the previous time and requires a new confirmation.',
                style: const TextStyle(color: campusMuted),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: title,
                enabled: !busy,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Session title'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter a title.' : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy ? null : pick,
                icon: const Icon(Icons.event_outlined),
                label: Text(sessionTime(context, start)),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: duration,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Duration'),
                items: [
                  for (final v in [15, 30, 45, 60, 90, 120])
                    DropdownMenuItem(value: v, child: Text('$v minutes')),
                ],
                onChanged: busy ? null : (v) => setState(() => duration = v!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: mode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Meeting mode'),
                items: [
                  for (final v in ['Online', 'On campus'])
                    DropdownMenuItem(value: v, child: Text(v)),
                ],
                onChanged: busy ? null : (v) => setState(() => mode = v!),
              ),
              const SizedBox(height: 16),
              if (mode == 'Online')
                TextFormField(
                  controller: link,
                  enabled: !busy,
                  maxLength: 500,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Meeting link (optional)',
                    hintText: 'https://meet.google.com/...',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final uri = Uri.tryParse(v!.trim());
                    return uri != null &&
                            uri.scheme == 'https' &&
                            uri.host.isNotEmpty &&
                            uri.userInfo.isEmpty
                        ? null
                        : 'Enter a valid HTTPS link.';
                  },
                )
              else
                TextFormField(
                  controller: location,
                  enabled: !busy,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Campus meeting location',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Enter the meeting location.'
                      : null,
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: goals,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Session goals',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Describe what you want to cover.'
                    : null,
              ),
              if (error != null) CampusNotice(error!, tone: NoticeTone.error),
              if (busy) const LinearProgressIndicator(),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: const Text('Go back'),
                  ),
                  FilledButton(
                    onPressed: busy ? null : save,
                    child: Text(busy ? 'Sending…' : 'Send proposal'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
