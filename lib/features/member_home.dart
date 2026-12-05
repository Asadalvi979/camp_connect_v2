import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'administration.dart';
import 'home_data_cache.dart';
import 'recommendations.dart';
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
    required this.onProfile,
  });
  final Map<String, dynamic> account;
  final HomeDataCache cache;
  final ValueChanged<String> onDiscover;
  final VoidCallback onMessages, onCommunities, onProfile;
  @override
  State<MemberHome> createState() => _MemberHomeState();
}

class _MemberHomeState extends State<MemberHome> with WidgetsBindingObserver {
  Map<String, dynamic>? data;
  bool loading = false;
  String? error;
  String query = '';
  final search = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    data = widget.cache.peek('overview');
    // Begin discovery alongside the overview, rather than after it renders.
    fetchRecommendations(widget.cache)
        .then<void>((_) {}, onError: (Object _) {});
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
          (await FirebaseFunctions.instance
                  .httpsCallable('getHomeOverview')
                  .call())
              .data,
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
          joined: true,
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

  IconData icon(String? kind) => switch (kind) {
    'session' => Icons.event_outlined,
    'community' => Icons.forum_outlined,
    'project' => Icons.work_outline,
    'resource' => Icons.bookmark_border,
    'messages' => Icons.chat_bubble_outline,
    'mentorship' => Icons.school_outlined,
    _ => Icons.assignment_outlined,
  };
  Widget itemCard(Map<String, dynamic> item) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => open(item),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: CampusColors.tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon(item['kind']), size: 21, color: campusTeal),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] ?? '',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['subtitle'] ?? '',
                    maxLines: item['kind'] == 'community' ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: campusMuted, height: 1.5),
                  ),
                  if (item['authorName'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Shared by ${item['authorName']}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (item['startsAt'] != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      sessionTime(
                        context,
                        DateTime.fromMillisecondsSinceEpoch(
                          (item['startsAt'] as num).toInt(),
                        ),
                      ),
                      style: const TextStyle(color: campusTeal),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusPill(item['status'] ?? 'Proposed'),
                        if (item['mode'] != null) StatusPill(item['mode']),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, size: 20, color: campusMuted),
          ],
        ),
      ),
    ),
  );
  Widget section(
    String title,
    String key,
    String empty, {
    String? failedKey,
    VoidCallback? more,
    String moreLabel = 'View all',
  }) {
    final values = rows(key);
    final failed = (data?['unavailable'] as List? ?? []).contains(
      failedKey ?? key,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (more != null)
                TextButton(onPressed: more, child: Text(moreLabel)),
            ],
          ),
          const SizedBox(height: 10),
          if (failed)
            const CampusNotice(
              'This section could not refresh. Use Refresh overview to try again.',
              tone: NoticeTone.warning,
            ),
          if (values.isEmpty && !failed) CampusNotice(empty),
          for (final item in values) itemCard(item),
        ],
      ),
    );
  }

  Widget attention() {
    final unavailable = (data?['unavailable'] as List? ?? [])
        .where((k) => ['messages', 'mentorship', 'projects'].contains(k))
        .isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Needs your attention',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (unavailable)
          const CampusNotice(
            'Some pending actions could not refresh. Check the relevant module or refresh this overview.',
            tone: NoticeTone.warning,
          ),
        if (rows('actions').isEmpty && !unavailable)
          const CampusNotice(
            'Nothing pending in this overview. Explore your communities or pick up where you left off.',
          ),
        for (final item in rows('actions')) itemCard(item),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.account['name'] ?? '')
        .toString()
        .trim()
        .split(' ')
        .first;
    final hour = DateTime.now().hour,
        greeting = hour < 12
            ? 'Good morning'
            : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final all = [
      for (final key in [
        'actions',
        'sessions',
        'activity',
        'projects',
        'saved',
        'applications',
      ])
        ...rows(key),
    ];
    final matches = all
        .where(
          (v) => '${v['title']} ${v['subtitle']} ${v['authorName'] ?? ''}'
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
    final seen = <String>{};
    matches.removeWhere(
      (v) =>
          !seen.add('${v['kind']}:${v['id']}:${v['title']}:${v['subtitle']}'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: CampusColors.tint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting${name.isEmpty ? '' : ', $name'}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Your campus, your next steps. See what matters today.',
                style: TextStyle(color: campusMuted, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: search,
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: 'Search your Home overview',
                  hintText:
                      'Communities, projects, sessions or saved resources',
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () => setState(() {
                            query = '';
                            search.clear();
                          }),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final entry in [
              ('Mentorship', Icons.school_outlined),
              ('Resources', Icons.menu_book_outlined),
              ('Projects', Icons.work_outline),
              ('People', Icons.people_outline),
            ])
              OutlinedButton.icon(
                onPressed: () => widget.onDiscover(entry.$1),
                icon: Icon(entry.$2, size: 18),
                label: Text(entry.$1),
              ),
            OutlinedButton.icon(
              onPressed: widget.onProfile,
              icon: const Icon(Icons.person_outline, size: 18),
              label: const Text('My profile'),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: loading ? null : load,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh overview'),
            ),
            if (data != null)
              Text(
                'Updated ${TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch((data!['generatedAt'] as num).toInt())).format(context)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        if (loading && data == null)
          const CampusLoading(label: 'Preparing your Home overview…')
        else if (loading)
          const LinearProgressIndicator(minHeight: 2),
        if (error != null) CampusNotice(error!, tone: NoticeTone.error),
        const SizedBox(height: 16),
        if (data == null && !loading && error == null)
          const CampusNotice('Your campus overview will appear here.'),
        if (data != null && query.isNotEmpty) ...[
          Text(
            'Overview matches (${matches.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          const Text(
            'Search covers loaded Home items. Use the shortcuts above to explore full directories.',
            style: TextStyle(color: campusMuted),
          ),
          const SizedBox(height: 12),
          if (matches.isEmpty)
            const CampusNotice(
              'No overview items match. Try another term or explore a campus directory.',
            ),
          for (final item in matches) itemCard(item),
        ] else if (data != null)
          LayoutBuilder(
            builder: (context, c) {
              final sessions = section(
                'Upcoming sessions',
                'sessions',
                'No upcoming sessions in this overview. Arrange a session from your mentorship.',
                failedKey: 'mentorship',
                more: () => widget.onDiscover('Mentorship'),
              );
              final activity = section(
                'Your community activity',
                'activity',
                'No recent posts in your joined communities. Join a community or start a useful discussion.',
                failedKey: 'communities',
                more: widget.onCommunities,
              );
              final projects = section(
                'Continue your projects',
                'projects',
                'Your team projects will appear here. Explore projects to find a team.',
                more: () => widget.onDiscover('Projects'),
              );
              final saved = section(
                'Saved for later',
                'saved',
                'Save a useful resource to keep it close. Your latest available bookmarks appear here.',
                more: () => widget.onDiscover('Resources'),
                moreLabel: 'Resources',
              );
              final applications = section(
                'Project application updates',
                'applications',
                'Your project application updates will appear here.',
                failedKey: 'projects',
                more: () => open({'kind': 'applications'}),
              );
              final updates = _HomeAnnouncements(
                category: widget.account['category'],
              );
              if (c.maxWidth < 1000) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    attention(),
                    RecommendationsFeed(cache: widget.cache),
                    sessions,
                    updates,
                    activity,
                    projects,
                    saved,
                    applications,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        attention(),
                        RecommendationsFeed(cache: widget.cache),
                        activity,
                        projects,
                        applications,
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  SizedBox(
                    width: 340,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [sessions, updates, saved],
                    ),
                  ),
                ],
              );
            },
          ),
        const SizedBox(height: 12),
        const Text(
          'A snapshot of recent campus activity. Open each module for its full list.',
          style: TextStyle(color: campusMuted),
        ),
      ],
    );
  }
}

class _HomeAnnouncements extends StatelessWidget {
  const _HomeAnnouncements({required this.category});
  final String category;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Campus updates',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AnnouncementsPage(category: category),
                ),
              ),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('announcements')
              .where('status', isEqualTo: 'Published')
              .where('audience', arrayContains: category)
              .orderBy('publishedAt', descending: true)
              .limit(20)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) {
              return const CampusNotice(
                'Campus updates are unavailable. Please try again later.',
                tone: NoticeTone.warning,
              );
            }
            if (!s.hasData) return const LinearProgressIndicator();
            final docs =
                s.data!.docs.where((d) {
                  final expiry = d.data()['expiresAt'] as Timestamp?;
                  return expiry == null ||
                      expiry.toDate().isAfter(DateTime.now());
                }).toList()..sort((a, b) {
                  final rank =
                      (b.data()['priority'] == 'Urgent' ? 1 : 0) -
                      (a.data()['priority'] == 'Urgent' ? 1 : 0);
                  return rank != 0
                      ? rank
                      : ((b.data()['publishedAt'] as Timestamp?)
                                    ?.millisecondsSinceEpoch ??
                                0)
                            .compareTo(
                              (a.data()['publishedAt'] as Timestamp?)
                                      ?.millisecondsSinceEpoch ??
                                  0,
                            );
                });
            if (docs.isEmpty) {
              return const CampusNotice(
                'No current announcements for your campus role.',
              );
            }
            return Column(
              children: [
                for (final d in docs.take(3))
                  AnnouncementCard(
                    data: d.data(),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AnnouncementDetail(id: d.id),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
