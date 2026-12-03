import 'messaging.dart';
import 'profile_components.dart';
import 'ui_components.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class Mentorship extends StatefulWidget {
  const Mentorship({super.key, required this.account});
  final Map<String, dynamic> account;
  @override
  State<Mentorship> createState() => _MentorshipState();
}

class _MentorshipState extends State<Mentorship> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final mentors = <Map<String, dynamic>>[];
  String? cursor;
  String search = '';
  String? error;
  bool busy = false;
  bool loaded = false;
  bool incoming = false;
  int requestLimit = 25;
  bool get canMentor =>
      ['Senior Student', 'Alumni'].contains(widget.account['category']);
  bool get canRequest =>
      ['Junior Student', 'Senior Student'].contains(widget.account['category']);

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<dynamic> call(String name, Map<String, dynamic> data) async {
    if (busy) return null;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      return (await FirebaseFunctions.instance.httpsCallable(name).call(data))
          .data;
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              error = e is FirebaseException ? e.message : 'Please try again.',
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
    });
  }

  Future<void> profile(Map<String, dynamic> mentor) async {
    final controller = TextEditingController();
    final form = GlobalKey<FormState>();
    final message = await showDialog<String>(
      context: context,
      builder: (context) => _MentorProfileDialog(
        mentor: mentor,
        canRequest: canRequest,
        controller: controller,
        form: form,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (message != null && mounted) {
      final result = await call('requestMentorship', {
        'mentorId': mentor['id'],
        'message': message,
      });
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mentorship request sent.')),
        );
      }
    }
  }

  Widget requests() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('mentorshipRequests')
        .where(incoming ? 'mentorId' : 'requesterId', isEqualTo: uid)
        .limit(requestLimit)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text(
          'Requests are unavailable. Please reconnect and try again.',
        );
      }
      if (!snapshot.hasData) return const LinearProgressIndicator();
      final docs = snapshot.data!.docs;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (docs.isEmpty) const Text('No mentorship requests yet.'),
          for (final doc in docs)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.data()[incoming ? 'requesterName' : 'mentorName'],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(doc.data()['message']),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: StatusPill(doc.data()['status']),
                    ),
                    if (doc.data()['status'] == 'Accepted')
                      TextButton.icon(
                        onPressed: busy
                            ? null
                            : () => openMemberChat(
                                context,
                                doc.data()[incoming
                                    ? 'requesterId'
                                    : 'mentorId'],
                              ),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Open conversation'),
                      ),
                    if (doc.data()['status'] == 'Pending')
                      Wrap(
                        children: [
                          for (final action
                              in incoming ? ['accept', 'reject'] : ['cancel'])
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => call('respondMentorship', {
                                      'id': doc.id,
                                      'action': action,
                                    }),
                              child: Text(
                                {
                                  'accept': 'Accept',
                                  'reject': 'Reject',
                                  'cancel': 'Cancel request',
                                }[action]!,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          if (docs.length == requestLimit)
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
    final matches = mentors
        .where(
          (m) => '${m['name']} ${m['skills']} ${m['department']}'
              .toLowerCase()
              .contains(search.toLowerCase()),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Your next chapter starts here',
          subtitle: 'Connect with senior students and alumni who can help you move forward.',
        ),
        if (canMentor)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Accepting mentorship requests'),
            value: widget.account['mentorshipAvailable'] != false,
            onChanged: busy
                ? null
                : (value) =>
                      call('setMentorshipAvailability', {'available': value}),
          ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) CampusNotice(error!, tone: NoticeTone.error),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search loaded mentors, skills or department',
          ),
          onChanged: (value) => setState(() => search = value),
        ),
        TextButton(
          onPressed: busy ? null : () => load(reset: true),
          child: const Text('Refresh mentors'),
        ),
        if (loaded && matches.isEmpty)
          const Text('No matching mentors in the loaded results.'),
        CampusGrid(
          children: [
            for (final mentor in matches)
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(18),
                  leading: MemberAvatar(mentor['name']),
                  title: Text(
                    mentor['name'],
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${mentor['category']} · ${mentor['department']}\n${mentor['available'] == true ? 'Available' : 'Unavailable'}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy ? null : () => profile(mentor),
                ),
              ),
          ],
        ),
        if (cursor != null)
          TextButton(
            onPressed: busy ? null : load,
            child: const Text('Load more mentors'),
          ),
        const SizedBox(height: 24),
        Text('My mentorships', style: Theme.of(context).textTheme.titleLarge),
        if (canMentor)
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Sent'),
                selected: !incoming,
                onSelected: (_) => setState(() {
                  incoming = false;
                  requestLimit = 25;
                }),
              ),
              ChoiceChip(
                label: const Text('Received'),
                selected: incoming,
                onSelected: (_) => setState(() {
                  incoming = true;
                  requestLimit = 25;
                }),
              ),
            ],
          ),
        requests(),
      ],
    );
  }
}

class _MentorProfileDialog extends StatelessWidget {
  const _MentorProfileDialog({
    required this.mentor,
    required this.canRequest,
    required this.controller,
    required this.form,
  });
  final Map<String, dynamic> mentor;
  final bool canRequest;
  final TextEditingController controller;
  final GlobalKey<FormState> form;

  String field(String key) => (mentor[key] ?? '').toString().trim();

  @override
  Widget build(BuildContext context) {
    final available = mentor['available'] == true;
    final skills = field('skills')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSection(
          title: 'About',
          icon: Icons.person_outline,
          child: Text(
            field('bio').isEmpty
                ? 'This member has not added an introduction yet.'
                : field('bio'),
            style: const TextStyle(height: 1.65),
          ),
        ),
        ProfileSection(
          title: 'Skills & expertise',
          icon: Icons.auto_awesome_outlined,
          child: skills.isEmpty
              ? const Text(
                  'No skills added yet.',
                  style: TextStyle(color: campusMuted),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final skill in skills) StatusPill(skill)],
                ),
        ),
      ],
    );
    final request = ProfileSection(
      title: 'Mentorship',
      icon: Icons.school_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                available
                    ? Icons.check_circle_outline
                    : Icons.pause_circle_outline,
                size: 18,
                color: available ? campusTeal : campusMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  available
                      ? 'Available for mentorship'
                      : 'Not accepting requests',
                  style: TextStyle(
                    color: available ? campusTeal : campusMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            canRequest && available
                ? 'Introduce yourself and share what you would like guidance with.'
                : available
                ? 'Students can request guidance from this mentor.'
                : 'You can view this profile and check back when requests reopen.',
            style: const TextStyle(color: campusMuted, height: 1.5),
          ),
          if (canRequest && available) ...[
            const SizedBox(height: 20),
            TextFormField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Your message',
                hintText: 'Tell them about your goals or a question…',
                alignLabelWithHint: true,
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Write a request message.'
                  : null,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(context, controller.text.trim());
                }
              },
              icon: const Icon(Icons.send_outlined, size: 18),
              label: const Text('Send request'),
            ),
          ],
        ],
      ),
    );
    return Dialog(
      constraints: const BoxConstraints(maxWidth: 900),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Member profile',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close profile',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CampusProfileHeader(
                  name: field('name'),
                  role: field('category'),
                  department: field('department'),
                  jobTitle: field('jobTitle'),
                  company: field('company'),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) => constraints.maxWidth >= 720
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: details),
                            const SizedBox(width: 20),
                            SizedBox(width: 320, child: request),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [details, request],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
