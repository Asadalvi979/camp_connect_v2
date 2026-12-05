import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'messaging.dart';
import 'profile_components.dart';
import 'ui_components.dart';

/// Reuses the existing server-authorized public directory projection.
class PeopleDirectory extends StatefulWidget {
  const PeopleDirectory({super.key});
  @override
  State<PeopleDirectory> createState() => _PeopleDirectoryState();
}

class _PeopleDirectoryState extends State<PeopleDirectory> {
  final members = <Map<String, dynamic>>[];
  String? cursor, error;
  String search = '', category = 'All';
  bool busy = false, loaded = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool reset = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await messageCall('listMessagingMembers', {
        'cursor': reset ? null : cursor,
      });
      if (!mounted) return;
      setState(() {
        if (reset) members.clear();
        for (final raw in data['members']) {
          final member = Map<String, dynamic>.from(raw);
          if (member['id'] != FirebaseAuth.instance.currentUser!.uid &&
              !members.any((m) => m['id'] == member['id'])) {
            members.add(member);
          }
        }
        cursor = data['cursor'];
        loaded = true;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'People could not be loaded. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = members
        .where(
          (m) =>
              (category == 'All' || m['category'] == category) &&
              '${m['name']} ${m['department']}'.toLowerCase().contains(
                search.toLowerCase(),
              ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          'Your campus, connected',
          subtitle: 'Meet students, seniors and alumni from your campus.',
        ),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search loaded people or departments',
          ),
          onChanged: (v) => setState(() => search = v),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in [
              'All',
              'Junior Student',
              'Senior Student',
              'Alumni',
            ])
              ChoiceChip(
                label: Text(c),
                selected: category == c,
                onSelected: (_) => setState(() => category = c),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (error != null)
          CampusNotice(
            error!,
            tone: NoticeTone.error,
            action: TextButton(
              onPressed: busy ? null : () => load(reset: true),
              child: const Text('Retry'),
            ),
          ),
        if (busy && !loaded)
          const CampusLoading(label: 'Finding campus members…')
        else if (busy)
          const LinearProgressIndicator(minHeight: 2),
        if (loaded && matches.isEmpty && !busy)
          const EmptyPanel(
            'No matching members',
            'Try another name, department or role.',
            icon: Icons.people_outline,
          ),
        CampusGrid(
          children: [
            for (final m in matches)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          MemberAvatar(m['name']),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m['name'],
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  m['category'],
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        (m['department'] as String).isEmpty
                            ? 'Campus member'
                            : m['department'],
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PublicMemberProfile(member: m),
                          ),
                        ),
                        child: const Text('View profile'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (cursor != null)
          TextButton(
            onPressed: busy ? null : load,
            child: const Text('Load more people'),
          ),
      ],
    );
  }
}

class PublicMemberProfile extends StatelessWidget {
  const PublicMemberProfile({super.key, required this.member});
  final Map<String, dynamic> member;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Member profile')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CampusProfileHeader(
              name: member['name'],
              role: member['category'],
              department: member['department'] ?? '',
            ),
            const SizedBox(height: 20),
            ProfileSection(
              title: 'Start a conversation',
              icon: Icons.chat_bubble_outline,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Connect with a campus member. Introduce yourself and let them know why you would like to talk.',
                    style: TextStyle(height: 1.6, color: campusMuted),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NewMessageScreen(peer: member),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Message request'),
                  ),
                ],
              ),
            ),
            const CampusNotice(
              'Start with an introduction. A private conversation opens after your request is accepted.',
            ),
          ],
        ),
      ),
    ),
  );
}
