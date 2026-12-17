import 'projects.dart';
import 'mentorship.dart';

import '../design/journal_tokens.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'messaging.dart';
import 'campus_discovery.dart';
import 'account_profile.dart';
import 'profile_components.dart';
import 'ui_components.dart';

class PeopleDirectory extends StatelessWidget {
  const PeopleDirectory({super.key});
  @override
  Widget build(BuildContext context) => const CampusDiscovery(peopleOnly: true);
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
        child: StreamBuilder<CampusRecord>(
          stream: campusStore.doc('profiles/${member['id']}').snapshots(),
          builder: (context, profile) {
            if (profile.hasError ||
                (profile.hasData && !profile.data!.exists)) {
              return const CampusNotice('This profile is unavailable.');
            }
            if (!profile.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(JournalTokens.sectionGap),
              children: [
                ProfileSummary(profile: profile.data!.data()!),
                if(profile.data!.data()!['category']=='Alumni') MentorProfileEntry(key:ValueKey(member['id']),id:member['id']),
                ProfileProjects(creatorId:member['id']),
                _ProfileContact(member: member),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _ProfileContact extends StatelessWidget {
  const _ProfileContact({required this.member});
  final Map<String, dynamic> member;
  @override
  Widget build(BuildContext context) {
    final uid = campusAuth.currentUser?.id;
    if (uid == null || uid == member['id']) return const SizedBox.shrink();
    // Reconciled conversations keep their original identifiers. RLS already
    // restricts this projection to the viewer's own participant pairs.
    return StreamBuilder<CampusRows>(
      stream: campusStore.collection('conversations')
          .where('participants', arrayContains: member['id']).limit(1).snapshots(),
      builder: (c, s) {
        if (s.hasError) {
          return const CampusNotice('Contact permissions are unavailable.');
        }
        if (!s.hasData) return const LinearProgressIndicator();
        final data = s.data!.docs.firstOrNull?.data();
        if ((data?['blockedBy'] as Map?)?.values.contains(true) == true) {
          return const CampusNotice(
            'Messaging is unavailable for this account.',
          );
        }
        return ProfileSection(
          title: 'Start a conversation',
          icon: Icons.chat_bubble_outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data?['status'] == 'Accepted'
                    ? 'Your conversation is available in Messages.'
                    : 'Send an introduction. Private messages require an accepted request.',
              ),
              if (data?['status'] != 'Accepted' && data?['status'] != 'Pending')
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
              if(data?['status']=='Accepted') FilledButton.icon(onPressed:()=>openMemberChat(context,member['id']),icon:const Icon(Icons.chat_outlined),label:const Text('Open conversation')),
              if (data?['status'] == 'Pending')
                const Text('A message request is pending.'),
            ],
          ),
        );
      },
    );
  }
}
