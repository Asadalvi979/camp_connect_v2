import 'package:flutter/material.dart';

import '../backend/authorized_refresh.dart';
import '../backend/campus_backend.dart';
import '../backend/campus_pages.dart';
import '../design/journal_tokens.dart';
import '../design/post_card.dart';
import 'campus_discovery.dart';
import 'community_composer.dart';
import 'community_discussion.dart';
import 'projects.dart';
import 'resources.dart';
import 'mentorship.dart';
import 'administration.dart';
import 'ui_components.dart';

class CampusFeed extends StatefulWidget {
  const CampusFeed({
    super.key,
    required this.account,
    required this.overview,
    required this.discover,
  });
  final CampusItem account;
  final VoidCallback overview;
  final ValueChanged<String> discover;
  @override
  State<CampusFeed> createState() => _CampusFeedState();
}

class _CampusFeedState extends State<CampusFeed> {
  final scroll = ScrollController();
  String filter = 'all';
  late CampusPages pager;
  String? pinned;
  static String identity(CampusItem r) =>
      '${r['kind']}/${r['group']}/${r['id']}';
  CampusPages makePager(String mode) => CampusPages(
    (after, size) => campusPage('campus_home_feed', {
      'feed_filter': mode,
      'page_size': size,
      'after_ms': after?['stamp'],
      'after_kind': after?['kind'],
      'after_group': after?['group'],
      'after_id': after?['id'],
    }),
  );
  @override
  void initState() {
    super.initState();
    pager = makePager(filter);
    scroll.addListener(pin);
  }

  void pin() {
    if (scroll.offset > 260 && pinned == null && pager.rows.isNotEmpty) {
      pinned = identity(pager.rows.first);
    }
    if (scroll.offset <= 4 && pinned != null) {
      setState(() => pinned = null);
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    pager.dispose();
    super.dispose();
  }

  void select(String value) {
    if (value == filter) return;
    pager.dispose();
    setState(() {
      filter = value;
      pager = makePager(value);
      pinned = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> compose(bool photos) async {
    final group = await choosePostCommunity(context);
    if (group == null || !mounted) return;
    final saved = await openPostDraft(
      context,
      group['id'],
      communityName: group['name'],
      startWithPhotos: photos,
    );
    if (saved == true && mounted) {
      refreshCampusData();
    }
  }

  Widget item(CampusItem r) {
    if (r['kind'] == 'notice') {
      return CommunityPostCard(
        author: r['authorName'] ?? 'Campus Administration',
        community: 'Campus notice',
        timestamp: campusTime(DateTime.fromMillisecondsSinceEpoch(r['stamp'])),
        title: r['title'] ?? '',
        body: r['content'] ?? '',
        category: r['categoryName'],
      );
    }
    final post = CampusRow(r['id'], {
      ...r,
      'createdAt': DateTime.fromMillisecondsSinceEpoch(r['stamp']),
      if (r['updatedAt'] is int)
        'updatedAt': DateTime.fromMillisecondsSinceEpoch(r['updatedAt']),
    });
    return DiscussionPost(
      post: post,
      communityName: r['communityName'],
      publicViewer: true,
      communityId: r['group'],
      uid: campusAuth.currentUser!.id,
      joined: true,
      onChanged: refreshCampusData,
    );
  }

  Widget header(bool aside) {
    final date = MaterialLocalizations.of(context)
        .formatFullDate(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(date, style: Theme.of(context).textTheme.labelMedium),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Campus feed',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            TextButton.icon(
              onPressed: widget.overview,
              icon: const Icon(Icons.event_note_outlined),
              label: Text(aside ? 'My requests' : 'Campus overview'),
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                MemberAvatar(
                  widget.account['name'] ?? 'Campus member',
                  radius: 16,
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => compose(false),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                    ),
                    child: const Text('Write a community post'),
                  ),
                ),
                IconButton(
                  tooltip: 'Add photo',
                  onPressed: () => compose(true),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                ),
                IconButton(
                  tooltip: 'Create project',
                  onPressed: () => openProjectDraft(context),
                  icon: const Icon(Icons.work_outline),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final entry in const {
              'all': 'All posts',
              'joined': 'My communities',
              'notices': 'Notices',
            }.entries)
              Semantics(
                selected: filter == entry.key,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    foregroundColor: filter == entry.key
                        ? JournalTokens.primary
                        : JournalTokens.muted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  onPressed: () => select(entry.key),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: filter == entry.key
                              ? JournalTokens.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(entry.value),
                    ),
                  ),
                ),
              ),
            IconButton(
              tooltip: 'Refresh feed',
              onPressed: refreshCampusData,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        ValueListenableBuilder(
          valueListenable: communityConnection,
          builder: (_, value, _) => value == CommunityConnection.reconnecting
              ? const CampusNotice(
                  'Live updates are reconnecting. You can still refresh the feed.',
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final aside =
          MediaQuery.sizeOf(context).width >= JournalTokens.aside &&
          c.maxWidth >= 940 &&
          MediaQuery.textScalerOf(context).scale(16) <= 22;
      return SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: JournalTokens.workspaceWidth,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: pager,
                    builder: (context, _) {
                      final index = pinned == null
                          ? -1
                          : pager.rows.indexWhere((r) => identity(r) == pinned);
                      final rows = index > 0
                          ? pager.rows.sublist(index)
                          : pager.rows;
                      return CustomScrollView(
                        controller: scroll,
                        key: const PageStorageKey('community-home'),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                            sliver: SliverToBoxAdapter(child: header(aside)),
                          ),
                          if (index > 0)
                            SliverToBoxAdapter(
                              child: TextButton(
                                onPressed: () {
                                  setState(() => pinned = null);
                                  scroll.jumpTo(0);
                                },
                                child: const Text('New posts available'),
                              ),
                            ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverList.builder(
                              itemCount: rows.length,
                              findChildIndexCallback: (key) {
                                final i = rows.indexWhere(
                                  (r) => ValueKey(identity(r)) == key,
                                );
                                return i < 0 ? null : i;
                              },
                              itemBuilder: (context, i) => Padding(
                                key: ValueKey(identity(rows[i])),
                                padding: const EdgeInsets.only(bottom: 8),
                                child: item(rows[i]),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.all(16),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                children: [
                                  if (pager.busy)
                                    const CampusLoading(
                                      label: 'Loading campus feed…',
                                    ),
                                  if (pager.error)
                                    CampusNotice(
                                      pager.accessDenied
                                          ? 'Your account no longer has access to this feed.'
                                          : 'Feed unavailable. Check your connection.',
                                      action: TextButton(
                                        onPressed: pager.refresh,
                                        child: const Text('Retry'),
                                      ),
                                    ),
                                  if (!pager.busy &&
                                      !pager.error &&
                                      rows.isEmpty)
                                    EmptyPanel(
                                      filter == 'notices'
                                          ? 'No current notices'
                                          : 'No posts yet',
                                      filter == 'notices'
                                          ? 'Announcements addressed to you will appear here.'
                                          : 'Posts from your eligible communities appear here.',
                                      icon: Icons.forum_outlined,
                                    ),
                                  if (pager.more)
                                    OutlinedButton(
                                      onPressed: pager.busy
                                          ? null
                                          : () {
                                              pinned = null;
                                              pager.next();
                                            },
                                      child: const Text('Load more posts'),
                                    ),
                                  if (pager.start != null)
                                    TextButton(
                                      onPressed: () {
                                        pinned = null;
                                        pager.refresh(newest: true);
                                        scroll.jumpTo(0);
                                      },
                                      child: const Text('Newest posts'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (aside)
                  SizedBox(
                    width: 300,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(0, 64, 16, 16),
                      child: CampusContext(
                        account: widget.account,
                        discover: widget.discover,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class CampusContext extends StatefulWidget {
  const CampusContext({
    super.key,
    required this.account,
    required this.discover,
  });
  final CampusItem account;
  final ValueChanged<String> discover;
  @override
  State<CampusContext> createState() => _CampusContextState();
}

class _CampusContextState extends State<CampusContext> {
  late final stream = authorizedSnapshots(
    read: read,
    changes: communityAccessChanges(),
    session: () => campusReadSession,
  );
  Future<List<CampusItem>> read() async {
    final alumni = widget.account['category'] == 'Alumni';
    final lists = await Future.wait([
      campusPage('campus_home_feed', {
        'feed_filter': 'notices',
        'page_size': 2,
      }),
      campusStore
          .collection('projects')
          .where('visibility', isEqualTo: 'Published')
          .where('status', isEqualTo: 'Open')
          .orderBy('createdAt', descending: true)
          .limit(2)
          .get()
          .then(
            (v) => [
              for (final r in v.docs)
                {'kind': 'project', 'id': r.id, 'title': r['title']},
            ],
          ),
      campusStore
          .collection('resources')
          .where('status', isEqualTo: 'Published')
          .orderBy('createdAt', descending: true)
          .limit(2)
          .get()
          .then(
            (v) => [
              for (final r in v.docs)
                {'kind': 'resource', 'id': r.id, 'title': r['title']},
            ],
          ),
      campusStore
          .collection('mentorshipRequests')
          .where(
            alumni ? 'mentorId' : 'requesterId',
            isEqualTo: campusAuth.currentUser!.id,
          )
          .where('status', isEqualTo: 'Pending')
          .limit(3)
          .get()
          .then(
            (v) => [
              for (final r in v.docs)
                {
                  'kind': 'mentorship',
                  'title': alumni ? r['requesterName'] : r['mentorName'],
                },
            ],
          ),
    ]);
    return lists.expand((l) => l).toList();
  }

  void open(CampusItem r) {
    if (r['kind'] == 'mentorship') {
      openMyMentorships(
        context,
        widget.account,
        incoming: widget.account['category'] == 'Alumni',
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => switch (r['kind']) {
          'notice' => AnnouncementsPage(category: widget.account['category']),
          'project' => ProjectDetail(id: r['id']),
          _ => ResourceDetailPage(id: r['id']),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, s) {
      if (s.hasError) {
        return CampusNotice(
          'Campus information unavailable.',
          action: TextButton(
            onPressed: refreshCampusData,
            child: const Text('Retry'),
          ),
        );
      }
      if (!s.hasData) {
        return const CampusLoading(label: 'Loading campus information…');
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final block in const {
            'Coming up': ['notice'],
            'On your radar': ['project', 'resource'],
            'Mentorship': ['mentorship'],
          }.entries)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      block.key,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (!s.data!.any((r) => block.value.contains(r['kind'])))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(switch (block.key) {
                          'Coming up' => 'No current announcements.',
                          'Mentorship' => 'No pending requests.',
                          _ => 'No open opportunities.',
                        }),
                      ),
                    for (final r in s.data!.where(
                      (r) => block.value.contains(r['kind']),
                    ))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(r['title'] ?? 'Mentorship request'),
                        subtitle: Text(
                          r['kind'] == 'notice' ? 'Campus notice' : r['kind'],
                        ),
                        onTap: () => open(r),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
