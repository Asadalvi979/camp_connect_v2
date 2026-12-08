import 'dart:async';

import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'community_composer.dart';
import 'community_editor.dart';
import 'community_photos.dart';
import 'ui_components.dart';

class CommunityDiscussion extends StatefulWidget {
  const CommunityDiscussion({
    super.key,
    required this.communityId,
    required this.name,
  });
  final String communityId, name;
  @override
  State<CommunityDiscussion> createState() => _CommunityDiscussionState();
}

class _CommunityDiscussionState extends State<CommunityDiscussion> {
  final uid = campusAuth.currentUser!.id;
  String get path => 'communities/${widget.communityId}';
  int limit = 25;
  bool joining = false;
  late final community = campusStore.doc(path).snapshots();
  late var membership = watchMembership();
  late var posts = watchPosts();

  Stream<CampusRecord> watchMembership() => campusStore
      .doc('accounts/$uid/memberships/${widget.communityId}')
      .snapshots();
  Stream<CampusRows> watchPosts() => campusStore
      .collection('$path/posts')
      .where('status', isEqualTo: 'Published')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots();

  Future<void> join() async {
    if (joining) return;
    setState(() => joining = true);
    try {
      await campusAction('setCommunityMembership', {
        'communityId': widget.communityId,
        'join': true,
      });
      if (mounted) setState(() => membership = watchMembership());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
                  : 'Could not join the group. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => joining = false);
    }
  }

  Future<void> publish() async {
    final operation = campusStore.collection('operations').doc().id;
    final draft = CommunityPostDraft(widget.communityId, uid, operation);
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CommunityComposer(
        heading: 'New post',
        title: '',
        allowPrompts: true,
        submitLabel: 'Publish',
        allowPhotos: true,
        onSubmit: draft.publish,
      ),
    );
    unawaited(draft.discardUnused());
    if (mounted && saved == true) setState(() => posts = watchPosts());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: StreamBuilder<CampusRecord>(
            stream: membership,
            builder: (context, access) {
              final joined =
                  access.hasData && !access.hasError && access.data!.exists;
              return StreamBuilder<CampusRows>(
                stream: posts,
                builder: (context, feed) {
                  final docs = feed.data?.docs;
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      StreamBuilder<CampusRecord>(
                        stream: community,
                        builder: (context, snapshot) {
                          final data = snapshot.data?.data();
                          if (snapshot.hasError ||
                              (snapshot.hasData && data == null)) {
                            return const CampusNotice(
                              'Group details are unavailable.',
                              tone: NoticeTone.warning,
                            );
                          }
                          if (data == null) {
                            return const LinearProgressIndicator();
                          }
                          final rules = (data['rules'] as String? ?? '').trim();
                          return Card(
                            semanticContainer: false,
                            color: CampusColors.tint,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CommunityIdentity(data: data),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          [data['category'], data['department']]
                                              .whereType<String>()
                                              .where((s) => s.isNotEmpty)
                                              .join(' · '),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if ((data['description'] as String? ?? '')
                                      .isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: Text(data['description']),
                                    ),
                                  if (rules.isNotEmpty)
                                    ExpansionTile(
                                      key: PageStorageKey(
                                        'rules-${widget.communityId}',
                                      ),
                                      tilePadding: EdgeInsets.zero,
                                      title: const Text('Group rules'),
                                      children: [
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            child: Text(rules),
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
                      OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        spacing: 12,
                        overflowSpacing: 6,
                        children: [
                          Semantics(
                            header: true,
                            container: true,
                            child: Text(
                              'Discussion',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          if (access.hasError)
                            TextButton(
                              onPressed: () => setState(
                                () => membership = watchMembership(),
                              ),
                              child: const Text('Retry membership'),
                            )
                          else if (access.hasData &&
                              access.connectionState != ConnectionState.waiting)
                            FilledButton.icon(
                              onPressed: joined
                                  ? publish
                                  : joining
                                  ? null
                                  : join,
                              icon: Icon(
                                joined
                                    ? Icons.edit_outlined
                                    : Icons.group_add_outlined,
                                size: 18,
                              ),
                              label: Text(
                                joined
                                    ? 'New post'
                                    : joining
                                    ? 'Joining…'
                                    : 'Join to participate',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (feed.hasError)
                        CampusNotice(
                          'Posts could not be loaded.',
                          tone: NoticeTone.warning,
                          action: TextButton(
                            onPressed: () =>
                                setState(() => posts = watchPosts()),
                            child: const Text('Retry'),
                          ),
                        )
                      else if (docs == null)
                        const CampusLoading(label: 'Loading discussions…')
                      else if (docs.isEmpty)
                        EmptyPanel(
                          'No posts yet',
                          joined
                              ? 'Start a discussion with the first post.'
                              : 'Join the group to start its first discussion.',
                          icon: Icons.forum_outlined,
                        )
                      else ...[
                        for (final doc in docs)
                          _DiscussionPost(
                            key: ValueKey(doc.id),
                            post: doc,
                            communityId: widget.communityId,
                            uid: uid,
                            joined: joined,
                            onChanged: () =>
                                setState(() => posts = watchPosts()),
                          ),
                        if (docs.length == limit)
                          TextButton(
                            onPressed: () => setState(() {
                              limit += 25;
                              posts = watchPosts();
                            }),
                            child: const Text('Load more posts'),
                          ),
                      ],
                    ],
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

class _DiscussionPost extends StatefulWidget {
  const _DiscussionPost({
    super.key,
    required this.post,
    required this.communityId,
    required this.uid,
    required this.joined,
    required this.onChanged,
  });
  final CampusRow post;
  final String communityId, uid;
  final bool joined;
  final VoidCallback onChanged;
  @override
  State<_DiscussionPost> createState() => _DiscussionPostState();
}

class _DiscussionPostState extends State<_DiscussionPost> {
  bool expanded = false, working = false;
  int replyLimit = 25;
  String get base =>
      'communities/${widget.communityId}/posts/${widget.post.id}';
  late var reaction = watchReaction();
  Stream<CampusRows>? replies;
  Stream<CampusRecord> watchReaction() =>
      campusStore.doc('$base/reactions/${widget.uid}').snapshots();
  Stream<CampusRows> watchReplies() => campusStore
      .collection('$base/comments')
      .where('status', isEqualTo: 'Published')
      .orderBy('createdAt', descending: true)
      .limit(replyLimit)
      .snapshots();
  @override
  void didUpdateWidget(_DiscussionPost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.joined && !oldWidget.joined) reaction = watchReaction();
  }

  Future<void> action(String name, Map<String, dynamic> fields) async {
    await campusAction(name, {
      'communityId': widget.communityId,
      'postId': widget.post.id,
      ...fields,
    });
  }

  Future<void> run(Future<void> Function() operation) async {
    if (working) return;
    setState(() => working = true);
    try {
      await operation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
                  : 'Could not complete the action. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> compose({bool editPost = false, CampusRow? editReply}) async {
    final operation = campusStore.collection('operations').doc().id;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CommunityComposer(
        heading: editPost
            ? 'Edit post'
            : editReply == null
            ? 'Reply to post'
            : 'Edit reply',
        title: editPost ? widget.post['title'] ?? '' : null,
        body: editPost ? widget.post['content'] : editReply?['content'] ?? '',
        submitLabel: editPost || editReply != null
            ? 'Save changes'
            : 'Send reply',
        existingPhotos: editPost
            ? postPhotoPaths(widget.post['photoPaths'])
            : const [],
        onSubmit: (title, content, _, _) => action(
          editPost
              ? 'editPost'
              : editReply == null
              ? 'addComment'
              : 'editComment',
          {
            'content': content,
            if (editPost) 'title': title,
            if (editReply != null) 'commentId': editReply.id,
            if (!editPost && editReply == null) 'operationId': operation,
          },
        ),
      ),
    );
    if (!mounted || saved != true) return;
    if (editPost) {
      widget.onChanged();
    } else {
      setState(() {
        expanded = true;
        replies = watchReplies();
      });
    }
  }

  Future<void> menu(String choice, {CampusRow? reply}) async {
    if (choice == 'edit') {
      await compose(editPost: reply == null, editReply: reply);
      return;
    }
    if (choice == 'report') {
      final reason = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Report post'),
          children: [
            for (final reason in [
              'Spam or misleading content',
              'Harassment or abuse',
              'Inappropriate content',
              'Other',
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, reason),
                child: Text(reason),
              ),
          ],
        ),
      );
      if (reason == null || !mounted) return;
      await run(() async {
        await action('reportPost', {'reason': reason});
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Report submitted.')));
        }
      });
      return;
    }
    final item = reply == null ? 'post' : 'reply';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete this $item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await run(() async {
      await action(reply == null ? 'editPost' : 'editComment', {
        'remove': true,
        'content': '',
        if (reply != null) 'commentId': reply.id,
      });
      if (!mounted) return;
      if (reply == null) {
        widget.onChanged();
      } else {
        setState(() => replies = watchReplies());
      }
    });
  }

  Widget options(bool owner, {CampusRow? reply}) => PopupMenuButton<String>(
    tooltip: reply == null ? 'Post options' : 'Reply options',
    enabled: !working,
    onSelected: (choice) => menu(choice, reply: reply),
    itemBuilder: (_) => [
      if (owner) const PopupMenuItem(value: 'edit', child: Text('Edit')),
      if (owner) const PopupMenuItem(value: 'remove', child: Text('Delete')),
      if (reply == null)
        const PopupMenuItem(value: 'report', child: Text('Report post')),
    ],
  );

  Widget thread() => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: CampusColors.background,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.joined)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => compose(),
              icon: const Icon(Icons.reply, size: 18),
              label: const Text('Write a reply'),
            ),
          ),
        StreamBuilder<CampusRows>(
          stream: replies,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(() => replies = watchReplies()),
                child: const Text('Retry replies'),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(8),
                child: Text('No replies yet.'),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final d in docs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                d['authorName'] ?? 'Campus member',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (d['authorId'] == widget.uid)
                              options(true, reply: d),
                          ],
                        ),
                        Text(d['content'] ?? ''),
                      ],
                    ),
                  ),
                if (docs.length == replyLimit)
                  TextButton(
                    onPressed: () => setState(() {
                      replyLimit += 25;
                      replies = watchReplies();
                    }),
                    child: const Text('Load more replies'),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.post.data();
    final photos = postPhotoPaths(data['photoPaths']);
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MemberAvatar(data['authorName'] ?? 'Campus member'),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['authorName'] ?? 'Campus member',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        campusTime(data['createdAt']),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                options(data['authorId'] == widget.uid),
              ],
            ),
            if ((data['title'] as String? ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  data['title'],
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            if (photos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: StoredPostGallery(paths: photos),
              ),
            if ((data['content'] as String? ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  data['content'] ?? '',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            const Divider(),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                if (widget.joined)
                  StreamBuilder<CampusRecord>(
                    stream: reaction,
                    builder: (context, snapshot) {
                      final selected = snapshot.data?.exists == true;
                      return Semantics(
                        container: true,
                        selected: selected,
                        child: TextButton.icon(
                          onPressed:
                              working ||
                                  !snapshot.hasData ||
                                  snapshot.hasError ||
                                  snapshot.connectionState ==
                                      ConnectionState.waiting
                              ? null
                              : () => run(() async {
                                  await action('setPostReaction', {
                                    'helpful': !selected,
                                  });
                                  if (mounted) {
                                    setState(() => reaction = watchReaction());
                                  }
                                }),
                          icon: Icon(
                            selected ? Icons.favorite : Icons.favorite_border,
                            size: 18,
                          ),
                          label: const Text('Helpful'),
                        ),
                      );
                    },
                  ),
                Semantics(
                  container: true,
                  expanded: expanded,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      expanded = !expanded;
                      replies = expanded ? watchReplies() : null;
                    }),
                    icon: Icon(
                      expanded ? Icons.expand_less : Icons.chat_bubble_outline,
                      size: 18,
                    ),
                    label: const Text('Replies'),
                  ),
                ),
              ],
            ),
            if (expanded) thread(),
          ],
        ),
      ),
    );
  }
}
