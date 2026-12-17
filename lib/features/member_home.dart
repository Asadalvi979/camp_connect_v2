import 'dart:async';

import '../local/bookmarks.dart';
import '../local/session.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'administration.dart';
import 'home_data_cache.dart';
import 'home_feature_card.dart';
import '../design/member_home_style.dart';
import 'community_discussion.dart';
import 'community_directory.dart';
import '../design/journal_tokens.dart';
import 'mentorship_sessions.dart';
import 'mentorship.dart';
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
    this.contextOnly = false,
  });
  final Map<String, dynamic> account;
  final HomeDataCache cache;
  final bool contextOnly;
  final ValueChanged<String> onDiscover;
  final VoidCallback onMessages, onCommunities;
  @override
  MemberHomeState createState() => MemberHomeState();
}

class MemberHomeState extends State<MemberHome> {
  Map<String, dynamic>? data;
  bool loading = false;
  String? error;
  bool searching = false;
  String workTab = 'Projects';
  String query = '';
  final search = TextEditingController();
  final _anchors = {
    for (final section in HomeSection.values) section: GlobalKey(),
  };

  void goToSection(HomeSection section) {
    void reveal() {
      if (!mounted) return;
      final target = _anchors[section]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    }

    if (!searching) {
      reveal();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      searching = false;
      search.clear();
      query = '';
    });
    // Search replaces the dashboard; wait for its sections to be laid out again.
    WidgetsBinding.instance.addPostFrameCallback((_) => reveal());
  }

  String get cacheKey => widget.contextOnly ? 'campus-context' : 'overview';
  StreamSubscription<void>? communityUpdates;
  int accessRevision = 0;
  Timer? refreshBatch;
  @override
  void initState() {
    super.initState();

    communityUpdates = communityAccessChanges().listen((_) {
      if (!mounted) return;
      accessRevision++;
      widget.cache.invalidate(cacheKey);
      setState(() => data = data == null ? null : {...data!, 'activity': []});
      refreshBatch ??= Timer(const Duration(milliseconds: 80), () {
        refreshBatch = null;
        if (mounted && !loading) unawaited(load());
      });
    });
    load(force: false);
  }

  @override
  void dispose() {
    refreshBatch?.cancel();
    communityUpdates?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool force = true}) async {
    if (loading) return;
    final revision = accessRevision;
    final session = campusReadSession;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await widget.cache.read(cacheKey, () async {
        final overview = Map<String, dynamic>.from(
          await campusAction('getHomeOverview', {
            if (widget.contextOnly) 'contextOnly': true,
          }),
        );
        overview['saved'] = [];
        try {
          final rows = await visibleBookmarks(DeviceSession.current, limit: 6);
          overview['saved'] = [
            for (final r in rows)
              if (r['unavailable'] != true)
                {
                  'kind': 'resource',
                  'id': r['id'],
                  'title': r['title'],
                  'subtitle': [
                    r['subject'],
                    r['course'],
                  ].whereType<String>().join(' · '),
                },
          ];
        } catch (_) {
          overview['unavailable'] = [...?overview['unavailable'], 'saved'];
        }
        return overview;
      }, force: force);
      if (mounted &&
          revision == accessRevision &&
          session == campusReadSession) {
        setState(() => data = Map<String, dynamic>.from(value));
      }
    } catch (_) {
      if (mounted &&
          revision == accessRevision &&
          session == campusReadSession) {
        setState(
          () => error = 'Your overview could not refresh. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
        if (revision != accessRevision && refreshBatch == null) {
          unawaited(load());
        }
      }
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
        await openMyMentorships(context, widget.account, incoming: true);
        if (mounted) await load();
        return;
    }
    if (page != null && mounted) {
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
    final hasPostText =
        activity && (item['subtitle'] as String? ?? '').isNotEmpty;
    return _HomeLine(
      title: hasPostText ? item['subtitle'] : item['title'] ?? '',
      detail: hasPostText
          ? [item['title'], ?item['authorName']].join(' · ')
          : contextText,
      detailFirst: hasPostText,
      leading: activity
          ? MemberAvatar(
              (item['authorName'] ?? item['title'] ?? '').toString(),
              radius: 18,
              backgroundColor: HomeStyle.tint,
              foregroundColor: HomeStyle.navy,
            )
          : Icon(icon(item['kind']), size: 21, color: HomeStyle.navy),
      onTap: () => open(item),
    );
  }

  Widget feature(Map<String, dynamic>? session) {
    if (session == null) {
      return HomeFeatureCard(
        label: 'Campus communities',
        title: 'Explore your communities',
        detail: '',
        action: 'Browse communities',
        onPressed: widget.onCommunities,
      );
    }
    final start = session['startsAt'];
    final date = start is num
        ? DateTime.fromMillisecondsSinceEpoch(start.toInt())
        : null;
    return HomeFeatureCard(
      label: 'Upcoming mentorship',
      title: session['title'] as String? ?? 'Mentorship session',
      detail: [
        ?session['subtitle'],
        if (date != null) _shortSessionTime(date),
        if (session['status'] == 'Proposed') 'Proposed',
      ].join(' · '),
      date: date,
      action: 'Session details',
      onPressed: () => open(session),
    );
  }

  String _shortSessionTime(DateTime date) {
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final day = DateUtils.isSameDay(date, today)
        ? 'Today'
        : DateUtils.isSameDay(date, tomorrow)
        ? 'Tomorrow'
        : MaterialLocalizations.of(context).formatMediumDate(date);
    return '$day, ${TimeOfDay.fromDateTime(date).format(context)}';
  }

  Widget requests(
    List<Map<String, dynamic>> actions,
    List<String> unavailable,
  ) {
    final first = actions.firstOrNull;
    final messagesOnly =
        actions.isNotEmpty &&
        actions.every((item) => item['kind'] == 'messages');
    return _HomeGroup(
      title: messagesOnly ? 'Message requests' : 'Pending requests',
      children: [
        if (first == null)
          Text(
            unavailable.any(['messages', 'projects', 'mentorship'].contains)
                ? 'Some requests are unavailable.'
                : 'No pending requests.',
            style: const TextStyle(color: HomeStyle.muted),
          )
        else ...[
          Row(
            children: [
              if (first['kind'] == 'messages' || first['kind'] == 'mentorship')
                MemberAvatar(
                  first['subtitle'] ?? 'Campus member',
                  radius: 20,
                  backgroundColor: const Color(0xfffae8c4),
                  foregroundColor: const Color(0xff684818),
                )
              else
                Icon(icon(first['kind']), color: HomeStyle.navy),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      first['subtitle'] ?? 'Campus member',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: HomeStyle.ink,
                      ),
                    ),
                    Text(
                      first['title'] ?? 'Pending request',
                      style: const TextStyle(
                        fontSize: 13,
                        color: HomeStyle.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: HomeStyle.navy,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              onPressed: () => open(first),
              child: Text(switch (first['kind']) {
                'project' => 'Open project',
                'mentorship' => 'View mentorship',
                'session' => 'View session',
                _ => 'Review request',
              }),
            ),
          ),
          if (actions.length > 1)
            ExpansionTile(
              key: const PageStorageKey('home-other-requests'),
              title: Text('Other requests (${actions.length - 1})'),
              children: actions.skip(1).map(line).toList(),
            ),
        ],
      ],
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
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(empty, style: const TextStyle(color: HomeStyle.muted)),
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

  Widget dashboard() {
    final actions = rows('actions'),
        sessions = rows('sessions'),
        activity = rows('activity');
    final unavailable = List<String>.from(data?['unavailable'] ?? const []);
    final hero = sessions.isEmpty ? null : feature(sessions.first);
    final requestSection = requests(actions, unavailable);
    final remainingSessions = sessions.length > 1
        ? group('More upcoming sessions', sessions.sublist(1))
        : null;
    final feed = KeyedSubtree(
      key: _anchors[HomeSection.activity],
      child: group(
        'Community activity',
        activity,
        limit: 3,
        more: widget.onCommunities,
        moreLabel: 'Communities',
        empty: unavailable.contains('communities')
            ? null
            : 'New discussions from your communities will appear here.',
      ),
    );
    final workKey = switch (workTab) {
      'Saved' => 'saved',
      'Applications' => 'applications',
      _ => 'projects',
    };
    final work = KeyedSubtree(
      key: _anchors[HomeSection.work],
      child: group(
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
          padding: const EdgeInsets.only(bottom: 7),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final tab in ['Projects', 'Saved', 'Applications'])
                ChoiceChip(
                  label: Text(tab),
                  selected: workTab == tab,
                  showCheckmark: false,
                  selectedColor: HomeStyle.tint,
                  backgroundColor: HomeStyle.paper,
                  side: BorderSide.none,
                  labelStyle: const TextStyle(
                    color: HomeStyle.navy,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  onSelected: (_) => setState(() => workTab = tab),
                ),
            ],
          ),
        ),
      ),
    );
    if (widget.contextOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (unavailable.isNotEmpty)
            CampusNotice(
              'Some campus information could not refresh.',
              action: TextButton(
                onPressed: loading ? null : () => load(),
                child: const Text('Retry'),
              ),
            ),
          ?hero,
          MentorshipCounts(alumni:widget.account['category']=='Alumni',onOpen:()=>openMyMentorships(context,widget.account)),
          requestSection,
          ?remainingSessions,
          work,
        ],
      );
    }
    final updates = _HomeAnnouncements(
      category: widget.account['category'] ?? '',
    );
    return LayoutBuilder(
      builder: (context, c) {
        final wide =
            MediaQuery.sizeOf(context).width >= JournalTokens.aside &&
            c.maxWidth >= 715 &&
            MediaQuery.textScalerOf(context).scale(16) < 22;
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
                    flex: 19,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [?hero, feed, ?remainingSessions],
                    ),
                  ),
                  const SizedBox(width: 30),
                  Expanded(
                    flex: 9,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [requestSection, work, updates],
                    ),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  ?hero,
                  requestSection,
                  feed,
                  work,
                  ?remainingSessions,
                  updates,
                ],
              ),
          ],
        );
      },
    );
  }

  void toggleSearch() => setState(() {
    searching = !searching;
    if (!searching) {
      search.clear();
      query = '';
    }
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    if (widget.contextOnly) {
      if (error != null) {
        return CampusNotice(
          error!,
          action: TextButton(
            onPressed: loading ? null : () => load(),
            child: const Text('Retry'),
          ),
        );
      }
      if (data == null) {
        return const CampusLoading(label: 'Loading your overview…');
      }
      return dashboard();
    }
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
          key: _anchors[HomeSection.overview],
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context)
                        .formatFullDate(now)
                        .toUpperCase(),
                    style: HomeStyle.eyebrow,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Campus feed',
                    style: HomeStyle.heading(
                      MediaQuery.sizeOf(context).width >= 900 ? 38 : 30,
                    ),
                  ),
                ],
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 700)
              Tooltip(
                message: searching ? 'Close search' : 'Search Home',
                child: OutlinedButton.icon(
                  onPressed: toggleSearch,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HomeStyle.navy,
                    backgroundColor: HomeStyle.card,
                    side: const BorderSide(color: HomeStyle.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  icon: Icon(searching ? Icons.close : Icons.search, size: 18),
                  label: Text(searching ? 'Close search' : 'Search Home'),
                ),
              )
            else
              IconButton.outlined(
                tooltip: searching ? 'Close search' : 'Search Home',
                onPressed: toggleSearch,
                style: IconButton.styleFrom(
                  backgroundColor: HomeStyle.card,
                  foregroundColor: HomeStyle.navy,
                  side: const BorderSide(color: HomeStyle.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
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
        if (!searching)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Write a post'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Choose community')),
                        body: SafeArea(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: JournalTokens.readingWidth,
                              ),
                              child: ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  CommunityDirectory(
                                    uid: campusAuth.currentUser!.id,
                                    composerAccount: widget.account,
                                    onChanged: () {},
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.school_outlined),
                  label: const Text('Mentorship requests'),
                  onPressed: () => openMyMentorships(
                    context,
                    widget.account,
                    incoming: widget.account['category'] == 'Alumni',
                  ),
                ),
              ],
            ),
          ),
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
    color: Colors.transparent,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: HomeStyle.navy, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              spacing: 8,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: HomeStyle.heading(27)),
                ),
                if (more != null)
                  TextButton(
                    onPressed: more,
                    style: TextButton.styleFrom(
                      foregroundColor: HomeStyle.navy,
                    ),
                    child: Text(moreLabel ?? 'View all'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class _HomeLine extends StatelessWidget {
  const _HomeLine({
    required this.title,
    required this.detail,
    required this.leading,
    required this.onTap,
    this.detailFirst = false,
  });
  final String title, detail;
  final Widget leading;
  final VoidCallback onTap;
  final bool detailFirst;
  @override
  Widget build(BuildContext context) {
    final meta = Text(
      detail,
      style: const TextStyle(color: HomeStyle.muted, fontSize: 13, height: 1.4),
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: HomeStyle.line)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (detailFirst) meta,
                    Text(
                      title,
                      maxLines: detailFirst ? 2 : null,
                      overflow: detailFirst ? TextOverflow.ellipsis : null,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: HomeStyle.ink,
                      ),
                    ),
                    if (!detailFirst && detail.isNotEmpty) meta,
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, size: 18, color: HomeStyle.muted),
            ],
          ),
        ),
      ),
    );
  }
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
                color: HomeStyle.navy,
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
