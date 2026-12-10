import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'ui_components.dart';
import 'message_components.dart';
import 'profile_components.dart';

Future<dynamic> messageCall(String name, Map<String, dynamic> data) async =>
    (await campusAction(name, data));
Future<void> openMemberChat(
  BuildContext context,
  String peerId, {
  String intro = '',
}) async {
  try {
    final result = await messageCall('openConversation', {
      'peerId': peerId,
      'intro': intro,
    });
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ConversationScreen(id: result['id'])),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is CampusException &&
                    e.code == 'invalid-argument' &&
                    intro.trim().isEmpty
                ? 'Add an introduction to send your first request.'
                : e is CampusException
                ? e.message
                : 'Unable to open conversation.',
          ),
        ),
      );
    }
  }
}

class ConversationContactRole extends StatefulWidget {
  const ConversationContactRole({
    super.key,
    required this.id,
    this.badge = false,
  });
  final bool badge;
  final String id;
  @override
  State<ConversationContactRole> createState() =>
      _ConversationContactRoleState();
}

class _ConversationContactRoleState extends State<ConversationContactRole> {
  late Future<dynamic> role = messageCall('getConversationContact', {
    'id': widget.id,
  });
  @override
  void didUpdateWidget(covariant ConversationContactRole oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      role = messageCall('getConversationContact', {'id': widget.id});
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: role,
    builder: (context, snapshot) => widget.badge && snapshot.hasData
        ? Align(
            alignment: Alignment.centerLeft,
            child: StatusPill(snapshot.data['category']),
          )
        : Text(
            snapshot.hasError
                ? 'Role unavailable'
                : snapshot.hasData
                ? snapshot.data['category'] as String
                : 'Loading role…',
            style: const TextStyle(
              fontSize: 12,
              color: campusPrimary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
  );
}

class MessagesWorkspace extends StatefulWidget {
  const MessagesWorkspace({
    super.key,
    this.onOpen,
    this.showRequests = false,
    this.selectedId,
  });
  final bool showRequests;
  final String? selectedId;
  final ValueChanged<String>? onOpen;
  @override
  State<MessagesWorkspace> createState() => _MessagesWorkspaceState();
}

class _MessagesWorkspaceState extends State<MessagesWorkspace> {
  final uid = campusAuth.currentUser!.id;
  final search = TextEditingController();
  late String filter = widget.showRequests ? 'Requests' : 'All';
  static const filters = ['All', 'Unread', 'Requests', 'Blocked'];
  int limit = 30;
  late Stream<CampusRows> conversations = conversationQuery();

  Stream<CampusRows> conversationQuery() => campusStore
      .collection('conversations')
      .where('participants', arrayContains: uid)
      .orderBy('updatedAt', descending: true)
      .limit(limit)
      .snapshots();

  void refresh() => setState(() => conversations = conversationQuery());

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> open(String? id) async {
    if (id != null && widget.onOpen != null) {
      widget.onOpen!(id);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            id == null ? const NewMessageScreen() : ConversationScreen(id: id),
      ),
    );
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          overflowSpacing: 8,
          children: [
            Text('Inbox', style: Theme.of(context).textTheme.headlineMedium),
            FilledButton.icon(
              onPressed: () => open(null),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('New message'),
            ),
          ],
        ),
      ),
      TextField(
        controller: search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: 'Search conversations',
          suffixIcon: search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(search.clear),
                ),
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      StreamBuilder<CampusRows>(
        stream: conversations,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return CampusNotice(
              'Conversations could not be loaded.',
              tone: NoticeTone.warning,
              action: TextButton(
                onPressed: refresh,
                child: const Text('Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const CampusLoading(label: 'Loading conversations…');
          }
          final rows = snapshot.data!.docs
              .map((d) => _InboxConversation(d, uid))
              .toList();
          final counts = {
            for (final f in filters) f: rows.where((r) => r.matches(f)).length,
          };
          final term = search.text.trim().toLowerCase();
          final shown = rows
              .where((r) => r.matches(filter) && r.matchesSearch(term))
              .toList();
          final hasMore = rows.length == limit;
          final empty = switch (filter) {
            'Requests' => (
              'No message requests',
              'Incoming and sent requests appear here until reviewed.',
            ),
            'Unread' => (
              'All caught up',
              'Conversations with unread messages appear here.',
            ),
            'Blocked' => (
              'No blocked conversations',
              'Blocked conversations appear here.',
            ),
            _ => (
              'Your inbox is empty',
              'Choose New message to contact a campus member.',
            ),
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final f in filters)
                    ChoiceChip(
                      label: Text('$f (${counts[f]})'),
                      selected: f == filter,
                      showCheckmark: false,
                      selectedColor: campusPrimary,
                      labelStyle: TextStyle(
                        color: f == filter ? Colors.white : CampusColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => filter = f),
                    ),
                ],
              ),
              if (hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Search and counts cover the ${rows.length} loaded conversations.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 12),
              if (shown.isEmpty)
                EmptyPanel(
                  term.isEmpty ? empty.$1 : 'No matching conversations',
                  term.isEmpty
                      ? empty.$2
                      : 'Try another name or clear your search.',
                  icon: Icons.forum_outlined,
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final r in shown) ...[
                        if (r != shown.first)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                        ConversationTile(
                          key: ValueKey(r.doc.id),
                          name: r.name,
                          role: ConversationContactRole(id: r.doc.id),
                          preview: r.preview,
                          time: campusTime(r.doc['updatedAt']),
                          unread: r.unread,
                          selected: widget.selectedId == r.doc.id,
                          onTap: () => open(r.doc.id),
                        ),
                      ],
                    ],
                  ),
                ),
              if (hasMore)
                TextButton(
                  onPressed: () => setState(() {
                    limit += 30;
                    conversations = conversationQuery();
                  }),
                  child: const Text('Load older conversations'),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _InboxConversation {
  _InboxConversation(this.doc, this.uid);
  final CampusRow doc;
  final String uid;
  late final peer = (doc['participants'] as List).firstWhere((id) => id != uid);
  late final String name = doc['names'][peer] ?? 'Campus member';
  late final int unread =
      ((doc['incomingTotals']?[uid] as int? ?? 0) -
              (doc['readTotals']?[uid] as int? ?? 0))
          .clamp(0, 0x7fffffff);
  late final blocked = (doc['blockedBy'] as Map?)?.containsValue(true) == true;
  bool matches(String filter) => switch (filter) {
    'Unread' => unread > 0,
    'Requests' => doc['status'] == 'Pending',
    'Blocked' => blocked,
    _ => true,
  };
  String get preview {
    if (blocked) return 'Messaging blocked';
    if (doc['status'] == 'Pending') {
      return doc['requesterId'] == uid ? 'Request sent' : 'Incoming request';
    }
    if (doc['status'] == 'Rejected') return 'Request declined';
    final last = doc['lastMessage'] as String? ?? '';
    return last.isEmpty ? 'No messages yet' : last;
  }

  bool matchesSearch(String term) =>
      '$name ${doc['lastMessage'] ?? ''}'.toLowerCase().contains(term);
}

class NewMessageScreen extends StatefulWidget {
  const NewMessageScreen({super.key, this.peer});
  final Map<String, dynamic>? peer;
  @override
  State<NewMessageScreen> createState() => _NewMessageScreenState();
}

class _NewMessageScreenState extends State<NewMessageScreen> {
  final members = <Map<String, dynamic>>[];
  final intro = TextEditingController();
  String? cursor, error;
  final search = TextEditingController();
  Map<String, dynamic>? recipient;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.peer == null) {
      load();
    } else {
      recipient = widget.peer;
    }
  }

  @override
  void dispose() {
    search.dispose();
    intro.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await messageCall('listMessagingMembers', {
        'cursor': cursor,
      });
      if (mounted) {
        setState(() {
          members.addAll(
            (result['members'] as List).map(
              (v) => Map<String, dynamic>.from(v),
            ),
          );
          cursor = result['cursor'];
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = 'Unable to load members. Please retry.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = recipient;
    final term = search.text.trim().toLowerCase();
    final results = members.where(
      (m) =>
          m['id'] != campusAuth.currentUser!.id &&
          '${m['name']} ${m['department']}'.toLowerCase().contains(term),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('New message')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (person == null) ...[
                  const SectionHeading('Choose a recipient'),
                  TextField(
                    controller: search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: 'Search members by name or department',
                      suffixIcon: search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(search.clear),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  if (results.isNotEmpty)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final m in results)
                            ListTile(
                              leading: MemberAvatar(m['name']),
                              title: Text(m['name']),
                              subtitle: Text(
                                [m['category'], m['department']]
                                    .whereType<String>()
                                    .where((s) => s.isNotEmpty)
                                    .join(' · '),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => setState(() => recipient = m),
                            ),
                        ],
                      ),
                    ),
                  if (!busy && error == null && results.isEmpty)
                    EmptyPanel(
                      term.isEmpty
                          ? 'No members available'
                          : 'No matching members',
                      term.isEmpty
                          ? 'Check back for campus members.'
                          : 'Try a different name or department.',
                      icon: Icons.person_search_outlined,
                    ),
                  if (busy) const LinearProgressIndicator(),
                  if (error != null)
                    CampusNotice(
                      error!,
                      tone: NoticeTone.warning,
                      action: TextButton(
                        onPressed: load,
                        child: const Text('Retry'),
                      ),
                    ),
                  if (cursor != null)
                    TextButton(
                      onPressed: busy ? null : load,
                      child: const Text('Load more members'),
                    ),
                ] else ...[
                  Card(
                    color: CampusColors.tint,
                    child: ListTile(
                      leading: MemberAvatar(person['name']),
                      title: Text(person['name']),
                      subtitle: Text(person['category'] ?? 'Campus member'),
                      trailing: widget.peer == null
                          ? IconButton(
                              tooltip: 'Change recipient',
                              icon: const Icon(Icons.swap_horiz),
                              onPressed: busy
                                  ? null
                                  : () => setState(() => recipient = null),
                            )
                          : null,
                    ),
                  ),
                  TextField(
                    controller: intro,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    enabled: !busy,
                    decoration: const InputDecoration(
                      labelText: 'Introduction',
                      alignLabelWithHint: true,
                      hintText: 'What would you like to talk about?',
                    ),
                  ),
                  Text(
                    'Add an introduction for a first request. Existing chats open directly.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.chat_bubble_outline),
                      onPressed: busy
                          ? null
                          : () async {
                              setState(() => busy = true);
                              await openMemberChat(
                                context,
                                person['id'],
                                intro: intro.text.trim(),
                              );
                              if (mounted) setState(() => busy = false);
                            },
                      label: Text(busy ? 'Opening…' : 'Open or request chat'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.id});
  final String id;
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with WidgetsBindingObserver {
  final uid = campusAuth.currentUser!.id;
  final composer = TextEditingController();
  String? error, operationId, pendingText, replyTo, pendingReply, failureCode;
  final scroll = ScrollController();
  bool nearLatest = true, foreground = true;
  int? initialRead;
  int latestSequence = 0;
  late final contact = messageCall('getConversationContact', {'id': widget.id});
  late var conversationStream = watchConversation();
  Stream<CampusRecord> watchConversation() =>
      campusStore.doc('conversations/${widget.id}').snapshots();
  late Stream<CampusRows> messageStream = messageQuery();
  Stream<CampusRows> messageQuery() => campusStore
      .collection('conversations/${widget.id}/messages')
      .orderBy('sequence', descending: true)
      .limit(limit)
      .snapshots();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    scroll.addListener(() {
      final next = scroll.offset <= 16;
      if (next != nearLatest && mounted) setState(() => nearLatest = next);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) {
      setState(() => foreground = state == AppLifecycleState.resumed);
    }
  }

  Future<void> send() async {
    if (busy) return;
    final content = pendingText ?? composer.text.trim();
    if (content.isEmpty) return;
    operationId ??= campusStore.collection('operations').doc().id;
    pendingText = content;
    pendingReply ??= replyTo;
    if (await call('sendMessage', {
          'content': content,
          'operationId': operationId,
          'replyTo': pendingReply,
        }) &&
        mounted) {
      setState(() {
        composer.clear();
        pendingText = null;
        operationId = null;
        replyTo = null;
        pendingReply = null;
      });
      if (scroll.hasClients) {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } else if (mounted &&
        [
          'failed-precondition',
          'permission-denied',
          'invalid-argument',
          'not-found',
        ].contains(failureCode)) {
      // A definite rejection wrote nothing: allow correcting the preserved draft.
      setState(() {
        pendingText = null;
        pendingReply = null;
        operationId = null;
      });
    }
  }

  Future<void> showContact() => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Member profile'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(child: contactPreview()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Widget contactPreview() => FutureBuilder<dynamic>(
    future: contact,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const CampusNotice(
          'Profile details are unavailable. You can still review the request.',
        );
      }
      if (!snapshot.hasData) {
        return const CampusLoading(label: 'Loading member profile…', rows: 1);
      }
      final p = snapshot.data;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CampusProfileHeader(
            name: p['name'],
            role: p['category'],
            department: p['department'] ?? '',
          ),
          if ((p['bio'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(p['bio']),
            ),
          if ((p['skills'] ?? '').toString().isNotEmpty)
            Text(
              'Skills: ${p['skills']}',
              style: const TextStyle(color: campusMuted),
            ),
        ],
      );
    },
  );

  bool busy = false;
  int limit = 40, marked = 0;
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    composer.dispose();
    super.dispose();
  }

  Future<bool> call(String name, Map<String, dynamic> fields) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
      failureCode = null;
    });
    try {
      await messageCall(name, {'id': widget.id, ...fields});
      if (mounted) {
        setState(() {
          conversationStream = watchConversation();
          if (name == 'sendMessage') messageStream = messageQuery();
        });
      }
      return true;
    } catch (e) {
      failureCode = e is CampusException ? e.code : null;
      if (mounted) {
        setState(
          () => error = e is CampusException ? e.message : 'Please try again.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> report(String messageId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Report message'),
        children: [
          for (final reason in [
            'Harassment or abuse',
            'Spam or misleading content',
            'Inappropriate content',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, reason),
              child: Text(reason),
            ),
        ],
      ),
    );
    if (reason != null &&
        mounted &&
        await call('reportMessage', {
          'messageId': messageId,
          'reason': reason,
        }) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted for review.')),
      );
    }
  }

  void markRead(int seen) {
    if (seen <= marked ||
        !nearLatest ||
        !foreground ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    marked = seen;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          !scroll.hasClients ||
          scroll.offset > 16 ||
          !nearLatest ||
          !foreground ||
          ModalRoute.of(context)?.isCurrent != true) {
        marked = 0;
        return;
      }
      try {
        await messageCall('markConversationRead', {
          'id': widget.id,
          'seen': seen,
        });
      } catch (_) {
        if (mounted) marked = 0;
      }
    });
  }

  Widget messages(
    Map<String, dynamic> conversation,
    String peer,
    String name,
    bool blocked,
  ) => StreamBuilder<CampusRows>(
    stream: messageStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return CampusNotice(
          'Messages could not be loaded.',
          tone: NoticeTone.warning,
          action: TextButton(
            onPressed: () => setState(() => messageStream = messageQuery()),
            child: const Text('Retry'),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const CampusLoading(label: 'Loading messages…');
      }
      final docs = snapshot.data!.docs;
      final incoming = docs.where((d) => d.data()['senderId'] != uid);
      if (incoming.isNotEmpty) {
        markRead(incoming.first.data()['recipientSequence']);
      }
      if (docs.isEmpty) {
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Text(
              blocked
                  ? 'No message history'
                  : 'Send the first message to $name.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      }
      // Reverse lists stay at the latest message only when already at the bottom.
      // Compensate for newly inserted content while the reader is further back.
      final newest = docs.first.data()['sequence'] as int;
      if (newest != latestSequence &&
          latestSequence != 0 &&
          !nearLatest &&
          scroll.hasClients) {
        final offset = scroll.offset, extent = scroll.position.maxScrollExtent;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && scroll.hasClients && !nearLatest) {
            scroll.jumpTo(
              (offset + scroll.position.maxScrollExtent - extent).clamp(
                0.0,
                scroll.position.maxScrollExtent,
              ),
            );
          }
        });
      }
      latestSequence = newest;
      final unread = incoming.where(
        (d) => (d.data()['recipientSequence'] as int) > (initialRead ?? 0),
      );
      final firstUnread = unread.isEmpty ? null : unread.last.id;
      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scroll,
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: docs.length + 1,
              itemBuilder: (context, index) {
                if (index == docs.length) {
                  return docs.length == limit
                      ? TextButton(
                          onPressed: () => setState(() {
                            limit += 40;
                            messageStream = messageQuery();
                          }),
                          child: const Text('Load earlier messages'),
                        )
                      : const SizedBox(height: 8);
                }
                final doc = docs[index],
                    d = doc.data(),
                    mine = d['senderId'] == uid;
                final date = (d['createdAt'] as DateTime);
                final older = index + 1 < docs.length
                    ? (docs[index + 1].data()['createdAt'] as DateTime)
                    : null;
                final newDay =
                    older == null ||
                    date.year != older.year ||
                    date.month != older.month ||
                    date.day != older.day;
                return Column(
                  key: ValueKey(doc.id),
                  children: [
                    if (newDay)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: campusMuted,
                          ),
                        ),
                      ),
                    if (doc.id == firstUnread)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: StatusPill('Unread messages'),
                      ),
                    MessageBubble(
                      content: d['content'],
                      mine: mine,
                      removed: d['removed'] == true,
                      time: TimeOfDay.fromDateTime(date).format(context),
                      read:
                          mine &&
                          (conversation['readTotals'][peer] ?? 0) >=
                              (d['recipientSequence'] ?? 1),
                      quote: d['replyTo'] == null
                          ? null
                          : LiveMessageQuote(
                              conversationId: widget.id,
                              messageId: d['replyTo'],
                              uid: uid,
                              peerName: name,
                            ),
                      onReply: busy || blocked || pendingText != null
                          ? null
                          : () => setState(() => replyTo = doc.id),
                      onReport: busy ? null : () => report(doc.id),
                    ),
                  ],
                );
              },
            ),
          ),
          if (!nearLatest)
            TextButton.icon(
              onPressed: () => scroll.animateTo(
                0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
              ),
              icon: const Icon(Icons.arrow_downward, size: 18),
              label: Text(
                incoming.isNotEmpty &&
                        incoming.first.data()['recipientSequence'] > marked
                    ? 'New messages · Go to latest'
                    : 'Go to latest',
              ),
            ),
        ],
      );
    },
  );
  Widget conversationLayout(Widget child) => LayoutBuilder(
    builder: (context, constraints) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (constraints.maxWidth >= 1100)
          SizedBox(
            width: 360,
            child: Material(
              color: Colors.white,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: MessagesWorkspace(
                  selectedId: widget.id,
                  onOpen: (id) {
                    if (id != widget.id) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ConversationScreen(id: id),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ),
        if (constraints.maxWidth >= 1100) const VerticalDivider(width: 1),
        Expanded(child: child),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => StreamBuilder<CampusRecord>(
    stream: conversationStream,
    builder: (context, snapshot) {
      if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
        return Scaffold(
          appBar: AppBar(title: const Text('Conversation')),
          body: conversationLayout(
            Center(
              child: snapshot.hasError
                  ? CampusNotice(
                      'Conversation could not be loaded.',
                      tone: NoticeTone.warning,
                      action: TextButton(
                        onPressed: () => setState(
                          () => conversationStream = watchConversation(),
                        ),
                        child: const Text('Retry'),
                      ),
                    )
                  : snapshot.hasData
                  ? const EmptyPanel(
                      'Conversation unavailable',
                      'This conversation is no longer available to you.',
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      }
      final data = snapshot.data!.data()!,
          peer = (data['participants'] as List).firstWhere((v) => v != uid),
          name = data['names'][peer] as String;
      initialRead ??= (data['readTotals'][uid] ?? 0) as int;
      final ownBlock = data['blockedBy'][uid] == true,
          blocked = (data['blockedBy'] as Map).values.any((v) => v == true);
      return Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          toolbarHeight: MediaQuery.textScalerOf(context).scale(16) > 24
              ? 84
              : 64,
          title: Row(
            children: [
              MemberAvatar(name, radius: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    FutureBuilder<dynamic>(
                      future: contact,
                      builder: (_, s) => Text(
                        s.data?['category'] ?? 'Campus member',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'View member profile',
              onPressed: showContact,
              icon: const Icon(Icons.person_outline),
            ),
            PopupMenuButton<String>(
              enabled: !busy,
              tooltip: 'Conversation options',
              onSelected: (_) =>
                  call('setConversationBlock', {'blocked': !ownBlock}),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'block',
                  child: Text(ownBlock ? 'Unblock member' : 'Block member'),
                ),
              ],
            ),
          ],
        ),
        body: conversationLayout(
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                children: [
                  if (busy) const LinearProgressIndicator(),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  if (blocked)
                    CampusNotice(
                      ownBlock
                          ? 'You blocked this member.'
                          : 'Messaging is unavailable for this conversation.',
                      tone: NoticeTone.warning,
                      action: ownBlock
                          ? TextButton(
                              onPressed: busy
                                  ? null
                                  : () => call('setConversationBlock', {
                                      'blocked': false,
                                    }),
                              child: const Text('Unblock'),
                            )
                          : null,
                    ),
                  if (data['status'] != 'Accepted')
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          SectionHeading(
                            data['status'] == 'Rejected'
                                ? 'Request declined'
                                : data['requesterId'] == uid
                                ? 'Request sent'
                                : 'Message request',
                            subtitle: data['status'] == 'Rejected'
                                ? 'Messaging is closed for this request.'
                                : data['requesterId'] == uid
                                ? 'Waiting for $name to respond.'
                                : '$name would like to start a conversation.',
                          ),
                          if ((data['intro'] as String? ?? '').isNotEmpty)
                            Card(
                              color: CampusColors.tint,
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Introduction',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      data['intro'],
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (data['recipientId'] == uid &&
                              data['status'] == 'Pending' &&
                              !blocked)
                            Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              children: [
                                FilledButton.icon(
                                  onPressed: busy
                                      ? null
                                      : () => call('respondMessageRequest', {
                                          'decision': 'accept',
                                        }),
                                  icon: const Icon(Icons.check, size: 18),
                                  label: const Text('Accept'),
                                ),
                                OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => call('respondMessageRequest', {
                                          'decision': 'reject',
                                        }),
                                  child: const Text('Decline'),
                                ),
                              ],
                            ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: showContact,
                              icon: const Icon(Icons.person_outline),
                              label: const Text('View profile'),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Expanded(
                      key: const ValueKey('conversation-messages'),
                      child: messages(data, peer, name, blocked),
                    ),
                  if (data['status'] == 'Accepted' &&
                      !blocked &&
                      replyTo != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: LiveMessageQuote(
                              conversationId: widget.id,
                              messageId: replyTo!,
                              uid: uid,
                              peerName: name,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Cancel reply',
                            onPressed: busy || pendingText != null
                                ? null
                                : () => setState(() => replyTo = null),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                  if (pendingText != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              busy ? 'Sending message…' : 'Sending not confirmed. Your draft is kept here.',
                              style: TextStyle(
                                color: busy ? campusMuted : CampusColors.danger,
                              ),
                            ),
                          ),
                          if (!busy)
                            TextButton(
                              onPressed: blocked ? null : send,
                              child: const Text('Retry'),
                            ),
                        ],
                      ),
                    ),
                  if (data['status'] == 'Accepted' && !blocked)
                    ChatComposer(
                      controller: composer,
                      busy: busy,
                      pending: pendingText != null,
                      keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
                      onSend: send,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class LiveMessageQuote extends StatefulWidget {
  const LiveMessageQuote({
    super.key,
    required this.conversationId,
    required this.messageId,
    required this.uid,
    required this.peerName,
  });
  final String conversationId, messageId, uid, peerName;
  @override
  State<LiveMessageQuote> createState() => _LiveMessageQuoteState();
}

class _LiveMessageQuoteState extends State<LiveMessageQuote> {
  late Stream<CampusRecord> source = query();
  Stream<CampusRecord> query() => campusStore
      .doc(
        'conversations/${widget.conversationId}/messages/${widget.messageId}',
      )
      .snapshots();
  @override
  void didUpdateWidget(covariant LiveMessageQuote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.messageId != widget.messageId ||
        oldWidget.conversationId != widget.conversationId) {
      source = query();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<CampusRecord>(
    stream: source,
    builder: (_, snapshot) {
      final message = snapshot.data?.data();
      return MessageQuote(
        author: message == null
            ? 'Reply'
            : message['senderId'] == widget.uid
            ? 'You'
            : widget.peerName,
        content: snapshot.hasError
            ? 'Original message unavailable'
            : !snapshot.hasData
            ? 'Loading original message…'
            : message == null || message['removed'] == true
            ? 'Original message unavailable'
            : message['content'],
      );
    },
  );
}
