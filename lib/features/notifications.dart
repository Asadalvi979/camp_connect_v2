import 'administration.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'messaging.dart';
import 'projects.dart';
import 'ui_components.dart';

CollectionReference<Map<String, dynamic>> notificationCollection(String uid) =>
    FirebaseFirestore.instance.collection('accounts/$uid/notifications');

class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.doc('accounts/$uid').snapshots(),
      builder: (context, account) {
        if (account.hasData && account.data!.data()?['status'] != 'Active') {
          return IconButton(
            tooltip: 'Account updates',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AccountStatusScreen()),
            ),
          );
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: notificationCollection(uid)
              .where('read', isEqualTo: false)
              .limit(100)
              .snapshots(),
          builder: (context, snapshot) {
            final count = snapshot.data?.size ?? 0;
            final label = count >= 100 ? '99+' : '$count';
            return IconButton(
              tooltip: snapshot.hasError
                  ? 'Notifications unavailable'
                  : count > 0
                  ? 'Notifications, $label unread'
                  : 'Notifications',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              ),
              icon: Badge(
                isLabelVisible: count > 0 && !snapshot.hasError,
                label: Text(label),
                child: Icon(
                  snapshot.hasError
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_outlined,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool unreadOnly = false, busy = false;
  int limit = 25;
  Future<bool> markRead(List<String> ids) async {
    if (ids.isEmpty) return true;
    if (!mounted || busy) return false;
    setState(() => busy = true);
    try {
      // A fixed snapshot of IDs means notifications arriving during this operation
      // remain unread. Requests are bounded even after loading many pages.
      for (int i = 0; i < ids.length; i += 100) {
        await FirebaseFunctions.instance
            .httpsCallable('markNotificationsRead')
            .call({'ids': ids.sublist(i, (i + 100).clamp(0, ids.length))});
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FirebaseException
                  ? e.message ?? 'Could not mark notifications. Retry.'
                  : 'Could not mark notifications. Retry.',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    if (busy) return;
    if (doc['read'] != true && !await markRead([doc.id])) return;
    if (!mounted) return;
    final data = doc.data(), target = data['targetId'];
    final Widget? screen = switch (data['type']) {
      'account' => const AccountStatusScreen(),
      'announcement' => AnnouncementDetail(id: target),
      'conversation' => ConversationScreen(id: target),
      'mentorship' => MentorshipNotificationDetail(id: target),
      'project' => ProjectDetail(id: target),
      'projectDiscussion' => ProjectDiscussion(id: target),
      _ => null,
    };
    if (screen == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This notification has no available destination.'),
        ),
      );
    } else {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view notifications.')),
      );
    }
    Query<Map<String, dynamic>> query = notificationCollection(uid);
    if (unreadOnly) query = query.where('read', isEqualTo: false);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your campus updates',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Requests, conversations and project activity in one place.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: !unreadOnly,
                          onSelected: busy
                              ? null
                              : (_) => setState(() {
                                  unreadOnly = false;
                                  limit = 25;
                                }),
                        ),
                        ChoiceChip(
                          label: const Text('Unread'),
                          selected: unreadOnly,
                          onSelected: busy
                              ? null
                              : (_) => setState(() {
                                  unreadOnly = true;
                                  limit = 25;
                                }),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: query
                      .orderBy('createdAt', descending: true)
                      .limit(limit)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Notifications are unavailable. Check your connection and reopen this screen to retry.',
                          ),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data!.docs,
                        unreadIds = snapshot.data!.docs
                            .where((d) => d['read'] != true)
                            .map((d) => d.id)
                            .toList();
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 64),
                      children: [
                        if (docs.isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: busy || unreadIds.isEmpty
                                  ? null
                                  : () => markRead(unreadIds),
                              icon: const Icon(Icons.done_all),
                              label: const Text('Mark loaded as read'),
                            ),
                          ),
                        if (docs.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.notifications_none,
                                  size: 48,
                                  color: campusMuted,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  unreadOnly
                                      ? 'You’re all caught up.'
                                      : 'No notifications yet.',
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'New campus activity will appear here.',
                                ),
                              ],
                            ),
                          ),
                        for (final doc in docs)
                          Card(
                            color: doc['read'] == true
                                ? Colors.white
                                : const Color(0xffeff8f6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ListTile(
                                    enabled: !busy,
                                    onTap: () => open(doc),
                                    leading: CircleAvatar(
                                      backgroundColor: const Color(0xffe4f3f1),
                                      child: Icon(switch (doc['type']) {
                                        'mentorship' => Icons.school_outlined,
                                        'conversation' =>
                                          Icons.chat_bubble_outline,
                                        _ => Icons.groups_outlined,
                                      }, color: campusTeal),
                                    ),
                                    title: Text(
                                      doc['title'],
                                      style: TextStyle(
                                        fontWeight: doc['read'] == true
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        '${doc['body']}\n${campusTime(doc['createdAt'])}',
                                      ),
                                    ),
                                    isThreeLine: true,
                                    trailing: doc['read'] == true
                                        ? const Icon(Icons.chevron_right)
                                        : const Icon(
                                            Icons.circle,
                                            color: campusTeal,
                                            size: 10,
                                          ),
                                  ),
                                  if (doc['read'] != true)
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: busy
                                            ? null
                                            : () => markRead([doc.id]),
                                        child: const Text('Mark as read'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        if (docs.length >= limit)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() => limit += 25),
                            child: const Text('Load more notifications'),
                          ),
                        if (docs.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: Text(
                              'Opening an alert marks it as read. Deleted items or revoked access may make its destination unavailable.',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MentorshipNotificationDetail extends StatefulWidget {
  const MentorshipNotificationDetail({super.key, required this.id});
  final String id;
  @override
  State<MentorshipNotificationDetail> createState() =>
      _MentorshipNotificationDetailState();
}

class _MentorshipNotificationDetailState
    extends State<MentorshipNotificationDetail> {
  bool busy = false;
  Future<void> respond(String action) async {
    setState(() => busy = true);
    try {
      await FirebaseFunctions.instance.httpsCallable('respondMentorship').call({
        'id': widget.id,
        'action': action,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FirebaseException
                  ? e.message ?? 'Please retry.'
                  : 'Request failed. Please retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mentorship request')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .doc('mentorshipRequests/${widget.id}')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError || snapshot.hasData && !snapshot.data!.exists) {
          return const Center(
            child: Text('Request unavailable or access no longer allowed.'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final d = snapshot.data!.data()!,
            incoming = d['mentorId'] == FirebaseAuth.instance.currentUser?.uid;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          incoming ? d['requesterName'] : d['mentorName'],
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        StatusPill(d['status']),
                        const SizedBox(height: 16),
                        Text(d['message']),
                        const SizedBox(height: 16),
                        if (busy) const LinearProgressIndicator(),
                        if (d['status'] == 'Pending')
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final action
                                  in incoming
                                      ? ['accept', 'reject']
                                      : ['cancel'])
                                OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => respond(action),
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
                        if (d['status'] == 'Accepted')
                          FilledButton.icon(
                            onPressed: busy
                                ? null
                                : () => openMemberChat(
                                    context,
                                    incoming ? d['requesterId'] : d['mentorId'],
                                  ),
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text('Open conversation'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
