import 'resources.dart' show ResourceDetailPage;
import '../backend/campus_backend.dart';
import 'administration.dart';

import 'package:flutter/material.dart';

import 'messaging.dart';
import 'projects.dart';
import 'ui_components.dart';

CampusQuery notificationCollection(String uid) =>
    campusStore.collection('accounts/$uid/notifications');

class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = campusAuth.currentUser?.id;
    return uid == null
        ? const SizedBox.shrink()
        : _MemberBell(key: ValueKey(uid), uid: uid);
  }
}

class _MemberBell extends StatefulWidget {
  const _MemberBell({super.key, required this.uid});
  final String uid;
  @override
  State<_MemberBell> createState() => _MemberBellState();
}

class _MemberBellState extends State<_MemberBell> {
  late final account = campusStore.doc('accounts/${widget.uid}').snapshots();
  late var unread = watchUnread();
  Stream<CampusRows> watchUnread() =>
      notificationCollection(widget.uid)
          .where('read', isEqualTo: false)
          .limit(100)
          .snapshots();
  @override
  Widget build(BuildContext context) => StreamBuilder<CampusRecord>(
    stream: account,
    builder: (context, a) {
      final restricted = a.hasData && a.data!.data()?['status'] != 'Active';
      if (restricted) {
        return IconButton(
          tooltip: 'Account updates',
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AccountStatusScreen()),
          ),
        );
      }
      return StreamBuilder<CampusRows>(
        stream: unread,
        builder: (context, s) {
          final count = s.data?.size ?? 0,
              label = count >= 100 ? '99+' : '$count';
          return IconButton(
            tooltip: s.hasError
                ? 'Notifications unavailable'
                : count > 0
                ? 'Notifications, $label unread'
                : 'Notifications',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              );
              if (mounted) setState(() => unread = watchUnread());
            },
            icon: Badge(
              isLabelVisible: count > 0 && !s.hasError,
              label: Text(label),
              child: Icon(
                s.hasError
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

CampusRef? _alertTarget(CampusRow alert) {
  final id = alert['targetId'];
  if (id is! String || id.isEmpty || id.contains('/')) return null;
  final group = switch (alert['type']) {
    'conversation' => 'conversations',
    'announcement' => 'announcements',
    'resource' => 'resources',
    'mentorship' => 'mentorshipRequests',
    'project' || 'projectDiscussion' => 'projects',
    _ => null,
  };
  return group == null ? null : campusStore.collection(group).doc(id);
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool unreadOnly = false, busy = false;
  int limit = 25;
  late var notifications = watch();
  Stream<CampusRows> watch() {
    CampusQuery q = notificationCollection(campusAuth.currentUser!.id);
    if (unreadOnly) q = q.where('read', isEqualTo: false);
    return q.orderBy('createdAt', descending: true).limit(limit).snapshots();
  }

  void select(bool unread) {
    if (unread == unreadOnly) return;
    setState(() {
      unreadOnly = unread;
      limit = 25;
      notifications = watch();
    });
  }

  Future<void> markRead(List<String> ids) async {
    for (int i = 0; i < ids.length; i += 100) {
      await campusAction('markNotificationsRead', {
        'ids': ids.sublist(i, (i + 100).clamp(0, ids.length)),
      });
    }
  }

  Future<void> act(List<String> ids, {CampusRow? open}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await markRead(ids);
      if (!mounted) return;
      if (open == null) return;
      final ref = _alertTarget(open);
      final data = ref == null ? null : (await ref.get()).data();
      if (!mounted) return;
      final id = ref?.id ?? '';
      final Widget? page = switch (open['type']) {
        'account' => const AccountStatusScreen(),
        _ when data == null => null,
        'announcement' => AnnouncementDetail(id: id),
        'resource' => ResourceDetailPage(id:id),
        'conversation' => ConversationScreen(id: id),
        'mentorship' => MentorshipNotificationDetail(id: id),
        'project' => ProjectDetail(id: id),
        'projectDiscussion'
            when (data['members'] as List?)?.contains(
                  campusAuth.currentUser?.id,
                ) ==
                true =>
          ProjectDiscussion(id: id),
        _ => null,
      };
      if (page == null) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Item unavailable'),
            content: const Text(
              'This item was removed or you no longer have access.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      } else {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
                  : 'Could not load this update. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          if (campusAuth.currentUser != null) notifications = watch();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (campusAuth.currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to view notifications.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<CampusRows>(
              key: ValueKey(unreadOnly),
              stream: notifications,
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? const <CampusRow>[];
                final unreadIds = docs
                    .where((d) => d['read'] != true)
                    .map((d) => d.id)
                    .toList();
                return ListView.builder(
                  key: PageStorageKey('alerts-$unreadOnly'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  itemCount: 1 + docs.length + (docs.length == limit ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final tab in [false, true])
                                ChoiceChip(
                                  label: Text(tab ? 'Unread' : 'All'),
                                  selected: unreadOnly == tab,
                                  showCheckmark: false,
                                  selectedColor: campusPrimary,
                                  labelStyle: TextStyle(
                                    color: unreadOnly == tab
                                        ? Colors.white
                                        : CampusColors.ink,
                                  ),
                                  onSelected: busy ? null : (_) => select(tab),
                                ),
                              if (unreadIds.isNotEmpty)
                                TextButton.icon(
                                  onPressed: busy ? null : () => act(unreadIds),
                                  icon: const Icon(Icons.done_all, size: 18),
                                  label: const Text('Mark loaded as read'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (snapshot.hasError)
                            CampusNotice(
                              'Could not load notifications.',
                              tone: NoticeTone.warning,
                              action: TextButton(
                                onPressed: () =>
                                    setState(() => notifications = watch()),
                                child: const Text('Retry'),
                              ),
                            )
                          else if (!snapshot.hasData)
                            const CampusLoading(label: 'Loading notifications…')
                          else if (docs.isEmpty)
                            EmptyPanel(
                              unreadOnly
                                  ? 'All caught up'
                                  : 'No notifications yet',
                              unreadOnly
                                  ? 'You have read all your updates.'
                                  : 'Your campus updates will appear here.',
                              icon: Icons.notifications_none,
                            ),
                        ],
                      );
                    }
                    if (index > docs.length) {
                      return TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                limit += 25;
                                notifications = watch();
                              }),
                        child: const Text('Load more notifications'),
                      );
                    }
                    final d = docs[index - 1], read = d['read'] == true;
                    return _AlertTile(
                      key: ValueKey(d.id),
                      alert: d,
                      onOpen: busy
                          ? null
                          : () => act(read ? [] : [d.id], open: d),
                      onRead: busy || read ? null : () => act([d.id]),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertTile extends StatefulWidget {
  const _AlertTile({
    super.key,
    required this.alert,
    required this.onOpen,
    required this.onRead,
  });
  final CampusRow alert;
  final VoidCallback? onOpen, onRead;
  @override
  State<_AlertTile> createState() => _AlertTileState();
}

class _AlertTileState extends State<_AlertTile> {
  late final subject = _alertTarget(widget.alert)?.snapshots();
  @override
  Widget build(BuildContext context) {
    final d = widget.alert, read = d['read'] == true, type = d['type'];
    final (icon, category) = switch (type) {
      'conversation' => (Icons.forum_outlined, 'Conversation'),
      'mentorship' => (Icons.school_outlined, 'Mentorship'),
      'project' || 'projectDiscussion' => (Icons.work_outline, 'Project'),
      'announcement' => (Icons.campaign_outlined, 'Announcement'),
      'account' => (Icons.person_outline, 'Your account'),
      _ => (Icons.notifications_outlined, 'Campus update'),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: widget.onOpen,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: read
                            ? CampusColors.background
                            : CampusColors.tint,
                        foregroundColor: read ? campusMuted : campusPrimary,
                        child: Icon(icon, size: 19),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d['title'] ?? category,
                              style: TextStyle(
                                color: CampusColors.ink,
                                fontSize: 16,
                                fontWeight: read
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                              ),
                            ),
                            StreamBuilder<CampusRecord>(
                              stream: subject,
                              builder: (context, s) {
                                final v = s.data?.data(),
                                    uid = campusAuth.currentUser?.id;
                                String? name;
                                if (v != null) {
                                  if (type == 'conversation') {
                                    final peer = (v['participants'] as List?)
                                        ?.where((p) => p != uid)
                                        .firstOrNull;
                                    name = v['names']?[peer] as String?;
                                  } else if (type == 'mentorship') {
                                    name = v['mentorId'] == uid
                                        ? v['requesterName']
                                        : v['mentorName'];
                                  } else {
                                    name = v['title'] as String?;
                                  }
                                }
                                final text = s.hasData && v == null
                                    ? '$category · Item unavailable'
                                    : name == null
                                    ? category
                                    : '$category · $name';
                                return Text(
                                  text,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                );
                              },
                            ),
                            if (type != 'conversation' &&
                                (d['body'] as String? ?? '').isNotEmpty)
                              Text(
                                d['body'],
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            const SizedBox(height: 6),
                            Text(
                              '${read ? 'Read' : 'Unread'} · ${campusTime(d['createdAt'])}',
                              style: TextStyle(
                                fontSize: 12,
                                color: read ? campusMuted : campusPrimary,
                                fontWeight: read
                                    ? FontWeight.normal
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!read)
            IconButton(
              tooltip: 'Mark as read',
              icon: const Icon(Icons.done, size: 19),
              onPressed: widget.onRead,
            ),
        ],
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
      await campusAction('respondMentorship', {
        'id': widget.id,
        'action': action,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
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
    body: StreamBuilder<CampusRecord>(
      stream: campusStore.doc('mentorshipRequests/${widget.id}').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError || snapshot.hasData && !snapshot.data!.exists) {
          return const Center(
            child: Text('Request unavailable or access no longer allowed.'),
          );
        }
        if (!snapshot.hasData) {
          return const CampusLoading();
        }
        final d = snapshot.data!.data()!,
            incoming = d['mentorId'] == campusAuth.currentUser?.id;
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
