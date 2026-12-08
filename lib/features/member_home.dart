import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'administration.dart';
import 'home_data_cache.dart';
import 'community_discussion.dart';
import 'mentorship_sessions.dart';
import 'projects.dart';
import 'resources.dart';
import 'ui_components.dart';

class MemberHome extends StatefulWidget {
  const MemberHome({
    super.key,
    required this.account,
    required this.cache,
    required this.onDiscover,
    required this.onMessages,
    required this.onCommunities,
  });
  final Map<String, dynamic> account;
  final HomeDataCache cache;
  final ValueChanged<String> onDiscover;
  final VoidCallback onMessages, onCommunities;
  @override
  State<MemberHome> createState() => _MemberHomeState();
}

class _MemberHomeState extends State<MemberHome> with WidgetsBindingObserver {
  Map<String, dynamic>? data;
  bool loading = false;
  String? error;
  bool searching = false;
  String workTab = 'Projects';
  String query = '';
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    data = widget.cache.peek('overview');
    load(force: false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load(force: false);
  }

  Future<void> load({bool force = true}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await widget.cache.read(
        'overview',
        () async => Map<String, dynamic>.from(
          (await campusAction('getHomeOverview', {})),
        ),
        force: force,
      );
      if (mounted) setState(() => data = Map<String, dynamic>.from(value));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Your overview could not refresh. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> rows(String key) => (data?[key] as List? ?? [])
      .map((v) => Map<String, dynamic>.from(v))
      .toList();
  Future<void> open(Map<String, dynamic> item) async {
    Widget? page;
    switch (item['kind']) {
      case 'session':
        page = MentorshipSessionsPage(
          mentorshipId: item['id'],
          peerName: item['subtitle'],
        );
      case 'community':
        page = CommunityDiscussion(
          communityId: item['id'],
          name: item['title'],
        );
      case 'project':
        page = ProjectDetail(id: item['id']);
      case 'resource':
        page = ResourceDetailPage(id: item['id']);
      case 'applications':
        page = const MyProjectApplications();
      case 'messages':
        widget.onMessages();
        return;
      case 'mentorship':
        widget.onDiscover('Mentorship');
        return;
    }
    if (page != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
      if (mounted) await load();
    }
  }

  String when(Map<String, dynamic> item) {
    final value = item['startsAt'];
    if (value is! num) return '';
    final time = DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return sessionTime(context, time);
  }

  IconData icon(String? kind) => switch (kind) {
    'session' => Icons.event_outlined,
    'community' => Icons.forum_outlined,
    'project' || 'applications' => Icons.work_outline,
    'resource' => Icons.bookmark_border,
    'messages' => Icons.chat_bubble_outline,
    'mentorship' => Icons.school_outlined,
    _ => Icons.assignment_outlined,
  };

  Widget line(Map<String, dynamic> item) {
    final activity = item['kind'] == 'community';
    final contextText = [
      if (item['startsAt'] != null) when(item),
      if (activity && item['authorName'] != null) item['authorName'],
      if ((item['subtitle'] ?? '').toString().isNotEmpty) item['subtitle'],
      if (item['kind'] == 'session') ...[?item['status'], ?item['mode']],
    ].join(' · ');
    return _HomeLine(
      title: item['title'] ?? '',
      detail: contextText,
      previewLines: activity ? 3 : null,
      leading: activity
          ? MemberAvatar(
              (item['authorName'] ?? item['title'] ?? '').toString(),
              radius: 17,
            )
          : Icon(icon(item['kind']), size: 21, color: CampusColors.primary),
      onTap: () => open(item),
    );
  }

  Widget priority(Map<String, dynamic>? item, {required bool isAction}) {
    final heading = isAction
        ? 'Needs your attention'
        : item == null
        ? 'Get started'
        : 'Next session';
    final detail = item == null
        ? ''
        : [
            if (item['startsAt'] != null) when(item),
            if ((item['subtitle'] ?? '').toString().isNotEmpty)
              item['subtitle'],
            if (item['kind'] == 'session') ...[?item['status'], ?item['mode']],
          ].where((s) => s.toString().isNotEmpty).join(' · ');
    final button = switch (item?['kind']) {
      'project' => 'Open project',
      'mentorship' => 'View mentorship',
      'messages' => 'Review request',
      'session' => 'View session',
      _ => 'Browse communities',
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CampusColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isAction
                      ? Icons.inbox_outlined
                      : item == null
                      ? Icons.groups_outlined
                      : Icons.event_outlined,
                  color: CampusColors.apricot,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    heading,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item?['title'] ?? 'Explore campus communities',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                detail,
                style: const TextStyle(color: Colors.white, height: 1.4),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () =>
                  item == null ? widget.onCommunities() : open(item),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: CampusColors.primary,
              ),
              label: Text(button),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget group(
    String title,
    List<Map<String, dynamic>> items, {
    int limit = 2,
    VoidCallback? more,
    String? moreLabel,
    String? empty,
    Widget? controls,
  }) {
    return _HomeGroup(
      title: title,
      more: more,
      moreLabel: moreLabel,
      children: [
        ?controls,
        if (items.isEmpty && empty != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(empty, style: const TextStyle(color: campusMuted)),
          ),
        for (final item in items.take(limit)) line(item),
        if (items.length > limit)
          ExpansionTile(
            key: PageStorageKey('$title-$workTab'),
            title: Text('Show ${items.length - limit} more'),
            children: items.skip(limit).map(line).toList(),
          ),
      ],
    );
  }

  Widget schedule(List<Map<String, dynamic>> items) {
    final first = items.first;
    final date = DateTime.fromMillisecondsSinceEpoch(
      (first['startsAt'] as num).toInt(),
    );
    return _HomeGroup(
      title: 'Upcoming sessions',
      children: [
        _HomeLine(
          title: first['title'] ?? 'Mentorship session',
          detail: [
            when(first),
            [?first['subtitle'], ?first['status'], ?first['mode']].join(' · '),
          ].join('\n'),
          leading: Container(
            width: 46,
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CampusColors.apricot,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${date.day}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: CampusColors.onApricot,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          onTap: () => open(first),
        ),
        if (items.length > 1)
          ExpansionTile(
            key: const PageStorageKey('home-more-sessions'),
            title: Text('More sessions (${items.length - 1})'),
            children: items.skip(1).map(line).toList(),
          ),
      ],
    );
  }

  Widget dashboard() {
    final actions = rows('actions'),
        sessions = rows('sessions'),
        activity = rows('activity');
    final unavailable = List<String>.from(data?['unavailable'] ?? const []);
    final next = actions.firstOrNull ?? sessions.firstOrNull;
    final otherSessions = sessions
        .where(
          (session) =>
              next?['kind'] != 'session' ||
              next?['id'] != session['id'] ||
              next?['startsAt'] != session['startsAt'],
        )
        .toList();
    final showStarter =
        next == null &&
        activity.isEmpty &&
        rows('projects').isEmpty &&
        unavailable.isEmpty;
    final focus = <Widget>[
      if (next != null || showStarter)
        priority(next, isAction: actions.isNotEmpty),
      if (actions.length > 1)
        ExpansionTile(
          key: const PageStorageKey('home-other-requests'),
          title: Text('Other requests (${actions.length - 1})'),
          children: actions.skip(1).map(line).toList(),
        ),
    ];
    final feed = group(
      'Community activity',
      activity,
      limit: 3,
      more: widget.onCommunities,
      moreLabel: 'Communities',
      empty: unavailable.contains('communities')
          ? null
          : 'New discussions from your communities will appear here.',
    );
    final workKey = switch (workTab) {
      'Saved' => 'saved',
      'Applications' => 'applications',
      _ => 'projects',
    };
    final work = group(
      'Your work',
      rows(workKey),
      more: () {
        if (workTab == 'Applications') {
          open({'kind': 'applications'});
        } else {
          widget.onDiscover(workTab == 'Saved' ? 'Resources' : 'Projects');
        }
      },
      moreLabel: workTab == 'Applications'
          ? 'All applications'
          : workTab == 'Saved'
          ? 'Resources'
          : 'Projects',
      empty: unavailable.contains(workKey == 'saved' ? 'saved' : 'projects')
          ? null
          : switch (workKey) {
              'saved' => 'Resources you bookmark will appear here.',
              'applications' => 'Your project applications will appear here.',
              _ => 'Projects you own or join will appear here.',
            },
      controls: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 7),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final tab in ['Projects', 'Saved', 'Applications'])
              ChoiceChip(
                label: Text(tab),
                selected: workTab == tab,
                showCheckmark: false,
                onSelected: (_) => setState(() => workTab = tab),
              ),
          ],
        ),
      ),
    );
    final updates = _HomeAnnouncements(
      category: widget.account['category'] ?? '',
    );
    return LayoutBuilder(
      builder: (context, c) {
        final wide =
            c.maxWidth >= 820 &&
            MediaQuery.textScalerOf(context).scale(16) < 22;
        final calendar = otherSessions.isEmpty ? null : schedule(otherSessions);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (unavailable.isNotEmpty)
              CampusNotice(
                'Some Home sections could not refresh.',
                tone: NoticeTone.warning,
                action: TextButton(
                  onPressed: loading ? null : () => load(),
                  child: const Text('Retry'),
                ),
              ),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [...focus, feed],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [?calendar, work, updates],
                    ),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [...focus, ?calendar, feed, work, updates],
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.account['name'] ?? '')
        .toString()
        .trim()
        .split(' ')
        .first;
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final matches = <Map<String, dynamic>>[];
    if (query.isNotEmpty) {
      final seen = <String>{};
      for (final key in [
        'actions',
        'sessions',
        'activity',
        'projects',
        'saved',
        'applications',
      ]) {
        for (final item in rows(key)) {
          final text =
              "${item['title']} ${item['subtitle']} ${item['authorName'] ?? ''}"
                  .toLowerCase();
          if (text.contains(query.toLowerCase()) &&
              seen.add(
                "${item['kind']}:${item['id']}:${item['title']}:${item['subtitle']}",
              )) {
            matches.add(item);
          }
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatFullDate(now),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name.isEmpty ? greeting : '$greeting, $name',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: searching ? 'Close search' : 'Search Home',
              onPressed: () => setState(() {
                searching = !searching;
                if (!searching) {
                  search.clear();
                  query = '';
                }
              }),
              icon: Icon(searching ? Icons.close : Icons.search),
            ),
            IconButton(
              tooltip: 'Refresh overview',
              onPressed: loading ? null : () => load(),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (searching) ...[
          TextField(
            autofocus: true,
            controller: search,
            onChanged: (v) => setState(() => query = v.trim()),
            decoration: const InputDecoration(
              labelText: 'Search your Home overview',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (error != null)
          CampusNotice(
            error!,
            tone: NoticeTone.warning,
            action: TextButton(
              onPressed: loading ? null : () => load(),
              child: const Text('Retry'),
            ),
          ),
        if (data == null && loading)
          const CampusLoading(label: 'Loading your overview…')
        else if (data != null && query.isNotEmpty)
          group(
            'Search results',
            matches,
            limit: matches.length,
            empty: 'No matching items in your Home overview.',
          )
        else if (data != null)
          dashboard(),
      ],
    );
  }
}

class _HomeGroup extends StatelessWidget {
  const _HomeGroup({
    required this.title,
    required this.children,
    this.more,
    this.moreLabel,
  });
  final String title;
  final List<Widget> children;
  final VoidCallback? more;
  final String? moreLabel;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: CampusColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 6),
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.start,
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (more != null)
                TextButton(
                  onPressed: more,
                  child: Text(moreLabel ?? 'View all'),
                ),
            ],
          ),
        ),
        ...children,
      ],
    ),
  );
}

class _HomeLine extends StatelessWidget {
  const _HomeLine({
    required this.title,
    required this.detail,
    required this.leading,
    required this.onTap,
    this.previewLines,
  });
  final String title, detail;
  final Widget leading;
  final VoidCallback onTap;
  final int? previewLines;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: CampusColors.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    maxLines: previewLines,
                    overflow: previewLines == null
                        ? null
                        : TextOverflow.ellipsis,
                    style: const TextStyle(color: campusMuted, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 18, color: campusMuted),
        ],
      ),
    ),
  );
}

class _HomeAnnouncements extends StatefulWidget {
  const _HomeAnnouncements({required this.category});
  final String category;
  @override
  State<_HomeAnnouncements> createState() => _HomeAnnouncementsState();
}

class _HomeAnnouncementsState extends State<_HomeAnnouncements> {
  late var stream = _stream();
  Stream<CampusRows> _stream() => campusStore
      .collection('announcements')
      .where('status', isEqualTo: 'Published')
      .where('audience', arrayContains: widget.category)
      .orderBy('publishedAt', descending: true)
      .limit(20)
      .snapshots();
  @override
  void didUpdateWidget(_HomeAnnouncements old) {
    super.didUpdateWidget(old);
    if (old.category != widget.category) stream = _stream();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<CampusRows>(
    stream: stream,
    builder: (context, s) {
      final docs = (s.data?.docs ?? <CampusRow>[]).where((d) {
        final expiry = d.data()['expiresAt'] as DateTime?;
        return expiry == null || expiry.isAfter(DateTime.now());
      }).toList();
      // Input is newest first. Keep that order within each priority.
      final top =
          docs.where((d) => d.data()['priority'] == 'Urgent').firstOrNull ??
          docs.firstOrNull;
      return _HomeGroup(
        title: 'Campus updates',
        more: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AnnouncementsPage(category: widget.category),
          ),
        ),
        children: [
          if (s.hasError)
            const CampusNotice(
              'Campus updates are unavailable.',
              tone: NoticeTone.warning,
            )
          else if (!s.hasData)
            const LinearProgressIndicator()
          else if (top != null)
            _HomeLine(
              title: top.data()['title'] ?? 'Announcement',
              detail: [
                if (top.data()['priority'] == 'Urgent') 'Urgent',
                top.data()['issuedBy'] ?? 'Campus administration',
              ].join(' · '),
              leading: const Icon(
                Icons.campaign_outlined,
                color: CampusColors.primary,
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnnouncementDetail(id: top.id),
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'No current announcements.',
                style: TextStyle(color: campusMuted),
              ),
            ),
        ],
      );
    },
  );
}
