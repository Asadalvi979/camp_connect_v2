import '../backend/campus_backend.dart';
import 'messaging.dart';
import 'mentorship_sessions.dart';
import 'profile_components.dart';
import 'ui_components.dart';

import 'package:flutter/material.dart';

const mentorshipTopics = [
  'Career guidance',
  'Academic support',
  'Project guidance',
  'Portfolio review',
  'Interview preparation',
  'Other',
];
const mentorshipModes = ['Flexible', 'Online', 'On campus'];

Future<void> openMyMentorships(
  BuildContext context,
  Map<String, dynamic> account, {
  bool incoming = false,
}) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('My mentorships')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Mentorship(
                account: account,
                requestsOnly: true,
                initiallyIncoming: incoming,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

class Mentorship extends StatefulWidget {
  const Mentorship({
    super.key,
    required this.account,
    this.requestsOnly = false,
    this.initiallyIncoming = false,
  });
  final Map<String, dynamic> account;
  final bool requestsOnly, initiallyIncoming;
  @override
  State<Mentorship> createState() => _MentorshipState();
}

class _MentorshipState extends State<Mentorship> {
  final uid = campusAuth.currentUser!.id;
  final mentors = <Map<String, dynamic>>[];
  final searchController = TextEditingController();
  String? cursor, error;
  String search = '',
      role = 'All roles',
      department = 'All departments',
      requestStatus = 'All';
  bool availableOnly = false, busy = false, loaded = false, incoming = false;
  int requestLimit = 25;
  bool get canMentor =>
      ['Senior Student', 'Alumni'].contains(widget.account['category']);
  bool get canRequest =>
      ['Junior Student', 'Senior Student'].contains(widget.account['category']);

  @override
  void initState() {
    super.initState();
    incoming = canMentor && (widget.initiallyIncoming || !canRequest);
    if (!widget.requestsOnly) load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<dynamic> call(String name, Map<String, dynamic> data) async {
    if (busy) return null;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      return (await campusAction(name, data));
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException ? e.message : 'Please try again.',
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load({bool reset = false}) async {
    final result = await call('listMentors', {'cursor': reset ? null : cursor});
    if (result == null || !mounted) return;
    setState(() {
      if (reset) mentors.clear();
      for (final item in result['mentors']) {
        final mentor = Map<String, dynamic>.from(item);
        if (mentor['id'] != uid &&
            !mentors.any((m) => m['id'] == mentor['id'])) {
          mentors.add(mentor);
        }
      }
      cursor = result['cursor'];
      loaded = true;
      if (!mentors.any((m) => m['department'] == department)) {
        department = 'All departments';
      }
    });
  }

  Future<void> profile(Map<String, dynamic> mentor) async {
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MentorProfilePage(mentor: mentor, canRequest: canRequest),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mentorship request sent. Track it in My mentorships.'),
        ),
      );
    }
  }

  Future<void> settings() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _MentorSettings(account: widget.account),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mentorship preferences saved.')),
      );
      await load(reset: true);
    }
  }

  Future<void> respond(String id, String action) async {
    if (action == 'complete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Complete this mentorship?'),
          content: const Text(
            'This frees a mentee slot and moves the mentorship to Completed. Your conversation remains available.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep active'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Complete mentorship'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (await call('respondMentorship', {'id': id, 'action': action}) != null &&
        mounted) {
      await load(reset: true);
    }
  }

  Widget requests() => StreamBuilder<CampusRows>(
    // Keep the existing single-field query compatible with older records.
    stream: campusStore
        .collection('mentorshipRequests')
        .where(incoming ? 'mentorId' : 'requesterId', isEqualTo: uid)
        .limit(requestLimit)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const CampusNotice(
          'Requests are unavailable. Please reconnect and try again.',
          tone: NoticeTone.error,
        );
      }
      if (!snapshot.hasData) return const LinearProgressIndicator();
      final all = snapshot.data!.docs.toList()
        ..sort(
          (a, b) =>
              ((b.data()['updatedAt'] as DateTime?)?.millisecondsSinceEpoch ??
                      0)
                  .compareTo(
                    (a.data()['updatedAt'] as DateTime?)
                            ?.millisecondsSinceEpoch ??
                        0,
                  ),
        );
      final docs = all
          .where(
            (d) =>
                requestStatus == 'All' || d.data()['status'] == requestStatus,
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (docs.isEmpty)
            CampusNotice(
              requestStatus == 'All'
                  ? (incoming
                        ? 'No requests yet. Keep your expertise and availability up to date so students can find you.'
                        : 'Your mentorship journey starts with a request. Explore a mentor above to get started.')
                  : 'No $requestStatus mentorships in the loaded requests.',
            ),
          for (final doc in docs)
            Builder(
              builder: (context) {
                final data = doc.data(), status = data['status'];
                final name =
                    data[incoming ? 'requesterName' : 'mentorName'] as String;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            MemberAvatar(name),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  if (data[incoming
                                          ? 'requesterCategory'
                                          : 'mentorCategory'] !=
                                      null)
                                    Text(
                                      data[incoming
                                          ? 'requesterCategory'
                                          : 'mentorCategory'],
                                      style: const TextStyle(
                                        color: campusMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusPill(
                              status == 'Rejected' ? 'Declined' : status,
                            ),
                            if (data['topic'] != null)
                              StatusPill(data['topic']),
                            if (data['mode'] != null) StatusPill(data['mode']),
                          ],
                        ),
                        if (data['goal'] != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Mentorship goal',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(data['goal']),
                        ],
                        if (data['message'] != data['goal']) ...[
                          const SizedBox(height: 10),
                          Text(data['message']),
                        ],
                        const SizedBox(height: 14),
                        Text(switch (status) {
                          'Pending' =>
                            incoming
                                ? 'Review the goal and accept if you can help.'
                                : 'Waiting for the mentor to respond.',
                          'Accepted' => 'Start a conversation and agree on your next steps.',
                          'Completed' => 'Mentorship completed. You can revisit your conversation.',
                          'Rejected' => 'This request was declined. You can explore another mentor.',
                          _ => 'This request was cancelled.',
                        }, style: const TextStyle(color: campusMuted)),
                        if (['Accepted', 'Completed'].contains(status))
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MentorshipSessionsPage(
                                      mentorshipId: doc.id,
                                      peerName: name,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.event_outlined),
                                label: const Text('Sessions'),
                              ),
                              TextButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => openMemberChat(
                                        context,
                                        data[incoming
                                            ? 'requesterId'
                                            : 'mentorId'],
                                      ),
                                icon: const Icon(Icons.chat_bubble_outline),
                                label: const Text('Open conversation'),
                              ),
                              if (incoming && status == 'Accepted')
                                TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => respond(doc.id, 'complete'),
                                  child: const Text('Complete mentorship'),
                                ),
                            ],
                          ),
                        if (status == 'Pending')
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (incoming)
                                FilledButton(
                                  onPressed: busy
                                      ? null
                                      : () => respond(doc.id, 'accept'),
                                  child: const Text('Accept request'),
                                ),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => respond(
                                        doc.id,
                                        incoming ? 'reject' : 'cancel',
                                      ),
                                child: Text(
                                  incoming ? 'Decline' : 'Cancel request',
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
          if (all.length == requestLimit)
            TextButton(
              onPressed: () => setState(() => requestLimit += 25),
              child: const Text('Load more requests'),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (widget.requestsOnly) return requestSection();
    final departments =
        mentors
            .map((m) => m['department'].toString())
            .where((v) => v.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final matches = mentors
        .where(
          (m) =>
              '${m['name']} ${m['skills']} ${m['department']} ${m['jobTitle']} ${m['company']} ${m['help']}'
                  .toLowerCase()
                  .contains(search.toLowerCase()) &&
              (role == 'All roles' || m['category'] == role) &&
              (department == 'All departments' ||
                  m['department'] == department) &&
              (!availableOnly || m['available'] == true),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Find guidance. Build your future.',
          subtitle: 'Learn from senior students and alumni who have been where you are.',
        ),
        if (canMentor)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your mentoring space',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.account['mentorshipAvailable'] == false ? 'Requests paused' : 'Accepting requests when a slot is available'} · Up to ${widget.account['mentorshipCapacity'] ?? 5} active mentees',
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: busy ? null : settings,
                    icon: const Icon(Icons.tune),
                    label: const Text('Mentorship preferences'),
                  ),
                ],
              ),
            ),
          ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) CampusNotice(error!, tone: NoticeTone.error),
        const SizedBox(height: 16),
        TextField(
          controller: searchController,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search loaded mentors, skills or interests',
          ),
          onChanged: (v) => setState(() => search = v),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: constraints.maxWidth < 500 ? constraints.maxWidth : 190,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(role),
                  initialValue: role,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Mentor role'),
                  items: [
                    for (final value in [
                      'All roles',
                      'Senior Student',
                      'Alumni',
                    ])
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (v) => setState(() => role = v!),
                ),
              ),
              SizedBox(
                width: constraints.maxWidth < 500 ? constraints.maxWidth : 240,
                child: DropdownButtonFormField<String>(
                  key: ValueKey(department),
                  initialValue: department,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Department'),
                  items: [
                    for (final value in ['All departments', ...departments])
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (v) => setState(() => department = v!),
                ),
              ),
              FilterChip(
                label: const Text('Available only'),
                selected: availableOnly,
                onSelected: (v) => setState(() => availableOnly = v),
              ),
              TextButton(
                onPressed: () => setState(() {
                  role = 'All roles';
                  department = 'All departments';
                  availableOnly = false;
                  search = '';
                  searchController.clear();
                }),
                child: const Text('Clear filters'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${matches.length} mentors in loaded results',
              style: const TextStyle(color: campusMuted),
            ),
            TextButton.icon(
              onPressed: busy ? null : () => load(reset: true),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh mentors'),
            ),
          ],
        ),
        if (loaded && matches.isEmpty)
          const CampusNotice(
            'No mentors match these filters. Clear a filter or load more mentors.',
          ),
        CampusGrid(
          children: [
            for (final mentor in matches)
              MentorCard(
                mentor: mentor,
                onOpen: busy ? null : () => profile(mentor),
              ),
          ],
        ),
        if (cursor != null)
          TextButton(
            onPressed: busy ? null : load,
            child: const Text('Load more mentors'),
          ),
        const SizedBox(height: 32),
        requestSection(),
      ],
    );
  }

  Widget requestSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.requestsOnly && busy) const LinearProgressIndicator(),
      if (widget.requestsOnly && error != null)
        CampusNotice(error!, tone: NoticeTone.error),
      SectionHeading(
        widget.requestsOnly ? 'Requests' : 'My mentorships',
        subtitle: 'Track your requests and keep your conversations moving.',
      ),
      if (canMentor && canRequest)
        Wrap(
          spacing: 8,
          children: [
            for (final value in [false, true])
              ChoiceChip(
                label: Text(value ? 'As mentor' : 'As mentee'),
                selected: incoming == value,
                onSelected: (_) => setState(() {
                  incoming = value;
                  requestLimit = 25;
                }),
              ),
          ],
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in [
            'All',
            'Pending',
            'Accepted',
            'Completed',
            'Rejected',
            'Cancelled',
          ])
            ChoiceChip(
              label: Text(value == 'Rejected' ? 'Declined' : value),
              selected: requestStatus == value,
              onSelected: (_) => setState(() => requestStatus = value),
            ),
        ],
      ),
      const SizedBox(height: 16),
      requests(),
    ],
  );
}

class MentorCard extends StatelessWidget {
  const MentorCard({super.key, required this.mentor, required this.onOpen});
  final Map<String, dynamic> mentor;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MemberAvatar(mentor['name'], radius: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mentor['name'],
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      mentor['category'],
                      style: const TextStyle(color: campusPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            [
              mentor['jobTitle'],
              mentor['company'],
              mentor['department'],
            ].where((v) => v != null && v.toString().isNotEmpty).join(' · '),
            style: const TextStyle(color: campusMuted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                mentor['available'] == true ? 'Available' : 'Unavailable',
              ),
              Text(
                '${mentor['activeMentees'] ?? 0}/${mentor['capacity'] ?? 5} active mentees',
                style: const TextStyle(color: campusMuted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            (mentor['help'] ?? '').toString().isNotEmpty
                ? mentor['help']
                : (mentor['bio'] ?? '').toString().isNotEmpty
                ? mentor['bio']
                : 'Explore this mentor’s profile to learn more.',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(height: 1.6),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill
                  in (mentor['skills'] ?? '')
                      .toString()
                      .split(',')
                      .map((v) => v.trim())
                      .where((v) => v.isNotEmpty)
                      .take(4))
                StatusPill(skill),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('View mentor'),
          ),
        ],
      ),
    ),
  );
}

class MentorProfilePage extends StatelessWidget {
  const MentorProfilePage({
    super.key,
    required this.mentor,
    required this.canRequest,
  });
  final Map<String, dynamic> mentor;
  final bool canRequest;
  String field(String key) => (mentor[key] ?? '').toString().trim();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mentor profile')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CampusProfileHeader(
              name: field('name'),
              role: field('category'),
              department: field('department'),
              jobTitle: field('jobTitle'),
              company: field('company'),
            ),
            const SizedBox(height: 24),
            ProfileSection(
              title: 'About',
              icon: Icons.person_outline,
              child: Text(
                field('bio').isEmpty
                    ? 'This mentor has not added an introduction yet.'
                    : field('bio'),
                style: const TextStyle(height: 1.65),
              ),
            ),
            ProfileSection(
              title: 'Skills & expertise',
              icon: Icons.auto_awesome_outlined,
              child: field('skills').isEmpty
                  ? const Text('No skills added yet.')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final skill
                            in field('skills')
                                .split(',')
                                .map((v) => v.trim())
                                .where((v) => v.isNotEmpty))
                          StatusPill(skill),
                      ],
                    ),
            ),
            ProfileSection(
              title: 'How I can help',
              icon: Icons.school_outlined,
              child: Text(
                field('help').isEmpty
                    ? 'Share your goal in a request to discuss the guidance you need.'
                    : field('help'),
                style: const TextStyle(height: 1.65),
              ),
            ),
            ProfileSection(
              title: 'Availability & preferences',
              icon: Icons.event_available_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusPill(
                        mentor['available'] == true
                            ? 'Available for mentorship'
                            : 'Not accepting requests',
                      ),
                      StatusPill(
                        '${mentor['activeMentees'] ?? 0}/${mentor['capacity'] ?? 5} active mentees',
                      ),
                      StatusPill(
                        field('mode').isEmpty ? 'Flexible' : field('mode'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    field('timings').isEmpty
                        ? 'Agree on a suitable time in your conversation.'
                        : 'Preferred times: ${field('timings')}',
                  ),
                  if (field('languages').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Languages: ${field('languages')}'),
                  ],
                  const SizedBox(height: 20),
                  if (canRequest)
                    FilledButton.icon(
                      onPressed: mentor['available'] != true
                          ? null
                          : () async {
                              final sent = await showDialog<bool>(
                                context: context,
                                builder: (_) =>
                                    _MentorshipRequestForm(mentor: mentor),
                              );
                              if (sent == true && context.mounted) {
                                Navigator.pop(context, true);
                              }
                            },
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: const Text('Request mentorship'),
                    )
                  else
                    const Text(
                      'Students can request guidance from this mentor.',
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

class _MentorshipRequestForm extends StatefulWidget {
  const _MentorshipRequestForm({required this.mentor});
  final Map<String, dynamic> mentor;
  @override
  State<_MentorshipRequestForm> createState() => _MentorshipRequestFormState();
}

class _MentorshipRequestFormState extends State<_MentorshipRequestForm> {
  final form = GlobalKey<FormState>();
  final goal = TextEditingController(), message = TextEditingController();
  String topic = mentorshipTopics.first, mode = 'Flexible';
  String? error;
  bool busy = false;
  @override
  void dispose() {
    goal.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await campusAction('requestMentorship', {
        'mentorId': widget.mentor['id'],
        'topic': topic,
        'goal': goal.text.trim(),
        'message': message.text.trim(),
        'mode': mode,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is CampusException
              ? e.message
              : 'Unable to send. Please try again.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      constraints: const BoxConstraints(maxWidth: 600),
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
                'Request mentorship',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Tell ${widget.mentor['name']} what you would like to achieve.',
                style: const TextStyle(color: campusMuted),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                initialValue: topic,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Mentorship topic',
                ),
                items: [
                  for (final v in mentorshipTopics)
                    DropdownMenuItem(value: v, child: Text(v)),
                ],
                onChanged: busy ? null : (v) => setState(() => topic = v!),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: goal,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Your goal',
                  hintText: 'What would a successful mentorship help you do?',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Describe your mentorship goal.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: message,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Introduction',
                  hintText: 'Introduce yourself and share relevant context.',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Add a short introduction.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: mode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Preferred meeting mode',
                ),
                items: [
                  for (final v in mentorshipModes)
                    DropdownMenuItem(value: v, child: Text(v)),
                ],
                onChanged: busy ? null : (v) => setState(() => mode = v!),
              ),
              const SizedBox(height: 16),
              const Text(
                'This is a preference, not a booking. Agree on details after your mentor accepts.',
                style: TextStyle(color: campusMuted),
              ),
              if (error != null) CampusNotice(error!, tone: NoticeTone.error),
              if (busy) const LinearProgressIndicator(),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: busy ? null : send,
                    child: Text(busy ? 'Sending…' : 'Send request'),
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

class _MentorSettings extends StatefulWidget {
  const _MentorSettings({required this.account});
  final Map<String, dynamic> account;
  @override
  State<_MentorSettings> createState() => _MentorSettingsState();
}

class _MentorSettingsState extends State<_MentorSettings> {
  late bool available = widget.account['mentorshipAvailable'] != false;
  late int capacity = widget.account['mentorshipCapacity'] ?? 5;
  late String mode = widget.account['mentorshipMode'] ?? 'Flexible';
  late final help = TextEditingController(
    text: widget.account['mentorshipHelp'] ?? '',
  );
  late final timings = TextEditingController(
    text: widget.account['mentorshipTimings'] ?? '',
  );
  late final languages = TextEditingController(
    text: widget.account['mentorshipLanguages'] ?? '',
  );
  bool busy = false;
  String? error;
  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await campusAction('setMentorshipAvailability', {
        'available': available,
        'capacity': capacity,
        'help': help.text.trim(),
        'timings': timings.text.trim(),
        'languages': languages.text.trim(),
        'mode': mode,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is CampusException
              ? e.message
              : 'Unable to save. Please try again.';
        });
      }
    }
  }

  @override
  void dispose() {
    help.dispose();
    timings.dispose();
    languages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      constraints: const BoxConstraints(maxWidth: 600),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mentorship preferences',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Accepting requests'),
              subtitle: const Text(
                'Pausing does not end existing mentorships.',
              ),
              value: available,
              onChanged: busy ? null : (v) => setState(() => available = v),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: capacity,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Maximum active mentees',
              ),
              items: [
                for (var i = 1; i <= 20; i++)
                  DropdownMenuItem(value: i, child: Text('$i mentees')),
              ],
              onChanged: busy ? null : (v) => setState(() => capacity = v!),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: help,
              enabled: !busy,
              minLines: 2,
              maxLines: 4,
              maxLength: 600,
              decoration: const InputDecoration(
                labelText: 'How I can help',
                hintText: 'Career advice, portfolio reviews, project guidance…',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: timings,
              enabled: !busy,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Preferred timings (include time zone)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: languages,
              enabled: !busy,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Languages'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: mode,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Meeting preference',
              ),
              items: [
                for (final v in mentorshipModes)
                  DropdownMenuItem(value: v, child: Text(v)),
              ],
              onChanged: busy ? null : (v) => setState(() => mode = v!),
            ),
            if (error != null) CampusNotice(error!, tone: NoticeTone.error),
            if (busy) const LinearProgressIndicator(),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Saving…' : 'Save preferences'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
