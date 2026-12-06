import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'ui_components.dart';
import 'message_components.dart';
import 'profile_components.dart';

Future<dynamic> messageCall(String name, Map<String, dynamic> data) async =>
    (await FirebaseFunctions.instance.httpsCallable(name).call(data)).data;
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
            e is FirebaseException
                ? e.message ?? 'Please retry.'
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
              color: campusTeal,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
  );
}

class MessagesWorkspace extends StatefulWidget {
  const MessagesWorkspace({super.key, this.onOpen});
  final ValueChanged<String>? onOpen;
  @override
  State<MessagesWorkspace> createState() => _MessagesWorkspaceState();
}

class _MessagesWorkspaceState extends State<MessagesWorkspace> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  String filter = 'All', search = '';
  int limit = 30;
  late Stream<QuerySnapshot<Map<String, dynamic>>> conversations =
      conversationQuery();
  Stream<QuerySnapshot<Map<String, dynamic>>> conversationQuery() =>
      FirebaseFirestore.instance
          .collection('conversations')
          .where('participants', arrayContains: uid)
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .snapshots();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeading(
        'Your conversations',
        subtitle: 'A little guidance starts with a conversation.',
        action: IconButton.filledTonal(
          tooltip: 'New message',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NewMessageScreen()),
          ),
          icon: const Icon(Icons.edit_square),
        ),
      ),
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search loaded conversations',
        ),
        onChanged: (v) => setState(() => search = v),
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        children: [
          for (final f in ['All', 'Unread', 'Requests', 'Blocked'])
            ChoiceChip(
              label: Text(f),
              selected: f == filter,
              onSelected: (_) => setState(() => filter = f),
            ),
        ],
      ),
      const SizedBox(height: 16),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: conversations,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const EmptyPanel(
              'Unable to load messages',
              'Check your connection and try again.',
            );
          }
          if (!snapshot.hasData) {
            return const CampusLoading(label: 'Loading conversations…');
          }
          final docs = snapshot.data!.docs.where((doc) {
            final d = doc.data(),
                peer = (d['participants'] as List).firstWhere((v) => v != uid);
            final unread =
                (d['incomingTotals'][uid] ?? 0) - (d['readTotals'][uid] ?? 0);
            final blocked = (d['blockedBy'] as Map).values.any(
              (v) => v == true,
            );
            return '${d['names'][peer]} ${d['lastMessage'] ?? ''}'
                    .toLowerCase()
                    .contains(search.toLowerCase()) &&
                (filter == 'All' ||
                    filter == 'Unread' && unread > 0 ||
                    filter == 'Requests' && d['status'] == 'Pending' ||
                    filter == 'Blocked' && blocked);
          }).toList();
          return Column(
            children: [
              if (docs.isEmpty)
                const EmptyPanel(
                  'No conversations here yet',
                  'Start a message request or connect with an accepted mentor.',
                ),
              for (final doc in docs)
                Builder(
                  builder: (context) {
                    final d = doc.data(),
                        peer = (d['participants'] as List).firstWhere(
                          (v) => v != uid,
                        ),
                        name = d['names'][peer] as String;
                    final unread =
                        (d['incomingTotals'][uid] ?? 0) -
                        (d['readTotals'][uid] ?? 0);
                    return ConversationTile(
                      name: name,
                      role: ConversationContactRole(
                        key: ValueKey(doc.id),
                        id: doc.id,
                        badge: true,
                      ),
                      preview: d['status'] == 'Accepted'
                          ? (d['lastMessage'] == ''
                                ? 'Say hello to your campus connection'
                                : d['lastMessage'])
                          : '${d['status']} · ${d['requesterId'] == uid ? 'Sent request' : 'Received request'}',
                      time: campusTime(d['updatedAt']),
                      unread: unread,
                      onTap: () {
                        if (widget.onOpen != null) {
                          widget.onOpen!(doc.id);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ConversationScreen(id: doc.id),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              if (snapshot.data!.docs.length == limit)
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
  String search = '';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.peer == null) {
      load();
    } else {
      members.add(widget.peer!);
    }
  }

  @override
  void dispose() {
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('New message')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SectionHeading(
              'Connect with your campus',
              subtitle: 'Introduce yourself. A conversation opens when your request is accepted, or when you share an accepted mentorship.',
            ),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search loaded members',
              ),
              onChanged: (v) => setState(() => search = v),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: intro,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Introduce yourself',
                hintText: 'What would you like to talk about?',
              ),
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null) TextButton(onPressed: load, child: Text(error!)),
            for (final member in members.where(
              (m) =>
                  m['id'] != FirebaseAuth.instance.currentUser!.uid &&
                  '${m['name']} ${m['department']}'.toLowerCase().contains(
                    search.toLowerCase(),
                  ),
            ))
              Card(
                child: ListTile(
                  leading: MemberAvatar(member['name']),
                  title: Text(member['name']),
                  subtitle: Text(
                    '${member['category']} · ${member['department']}',
                  ),
                  trailing: const Icon(Icons.chat_bubble_outline),
                  onTap: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          await openMemberChat(
                            context,
                            member['id'],
                            intro: intro.text.trim(),
                          );
                          if (mounted) setState(() => busy = false);
                        },
                ),
              ),
            if (cursor != null)
              TextButton(
                onPressed: busy ? null : load,
                child: const Text('Load more members'),
              ),
          ],
        ),
      ),
    ),
  );
}

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.id});
  final String id;
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with WidgetsBindingObserver {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final composer = TextEditingController();
  String? error, operationId, pendingText, replyTo, pendingReply, failureCode;
  final scroll = ScrollController();
  bool nearLatest = true, foreground = true;
  int? initialRead;
  int latestSequence = 0;
  late final contact = messageCall('getConversationContact', {'id': widget.id});
  late final conversationStream = FirebaseFirestore.instance
      .doc('conversations/${widget.id}')
      .snapshots();
  late Stream<QuerySnapshot<Map<String, dynamic>>> messageStream =
      messageQuery();
  Stream<QuerySnapshot<Map<String, dynamic>>> messageQuery() =>
      FirebaseFirestore.instance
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
    operationId ??= FirebaseFirestore.instance
        .collection('operations')
        .doc()
        .id;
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
    setState(() {
      busy = true;
      error = null;
      failureCode = null;
    });
    try {
      await messageCall(name, {'id': widget.id, ...fields});
      return true;
    } catch (e) {
      failureCode = e is FirebaseException ? e.code : null;
      if (mounted) {
        setState(
          () =>
              error = e is FirebaseException ? e.message : 'Please try again.',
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
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: messageStream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const EmptyPanel(
          'Messages unavailable',
          'Check your connection and try again.',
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
        return const Center(
          child: EmptyPanel(
            'Your conversation starts here',
            'Say hello and share what you would like to discuss.',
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
                final date = (d['createdAt'] as Timestamp).toDate();
                final older = index + 1 < docs.length
                    ? (docs[index + 1].data()['createdAt'] as Timestamp)
                          .toDate()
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
  Widget build(
    BuildContext context,
  ) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: conversationStream,
    builder: (context, snapshot) {
      if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
        return Scaffold(
          appBar: AppBar(title: const Text('Conversation')),
          body: conversationLayout(
            Center(
              child: Text(
                snapshot.hasError
                    ? 'Conversation unavailable.'
                    : 'Loading conversation…',
              ),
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
        appBar: AppBar(
          title: Row(
            children: [
              MemberAvatar(name, radius: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, overflow: TextOverflow.ellipsis),
                    ConversationContactRole(id: widget.id),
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
              constraints: const BoxConstraints(maxWidth: 1000),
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
                    MaterialBanner(
                      content: Text(
                        ownBlock
                            ? 'You blocked this member. Unblock from the menu to resume.'
                            : 'Messaging is unavailable for this conversation.',
                      ),
                      actions: const [SizedBox.shrink()],
                    ),
                  if (data['status'] != 'Accepted')
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          SectionHeading(
                            'Message request',
                            subtitle: data['requesterId'] == uid
                                ? 'Your request is ${data['status'].toString().toLowerCase()}.'
                                : data['status'] == 'Rejected'
                                ? 'This request was declined.'
                                : 'Review their profile and introduction before accepting.',
                          ),
                          contactPreview(),
                          const SizedBox(height: 16),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                data['intro'],
                                style: const TextStyle(height: 1.6),
                              ),
                            ),
                          ),
                          if (data['recipientId'] == uid &&
                              data['status'] == 'Pending' &&
                              !blocked)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () => call('respondMessageRequest', {
                                            'decision': 'reject',
                                          }),
                                    child: const Text('Decline'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () => call('respondMessageRequest', {
                                            'decision': 'accept',
                                          }),
                                    child: const Text('Accept'),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 20),
                          const Text(
                            'You are in control. Messages can be sent after acceptance. You can block someone at any time.',
                            style: TextStyle(color: campusMuted),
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
                    SafeArea(
                      top: false,
                      minimum: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: composer,
                                readOnly: busy || pendingText != null,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: 3000,
                                decoration: const InputDecoration(
                                  hintText: 'Write a message…',
                                  counterText: '',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filled(
                              tooltip: pendingText != null && !busy
                                  ? 'Retry message'
                                  : 'Send message',
                              onPressed: busy ? null : send,
                              icon: busy && pendingText != null
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      pendingText != null
                                          ? Icons.refresh
                                          : Icons.send_outlined,
                                    ),
                            ),
                          ],
                        ),
                      ),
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
  late Stream<DocumentSnapshot<Map<String, dynamic>>> source = query();
  Stream<DocumentSnapshot<Map<String, dynamic>>> query() => FirebaseFirestore
      .instance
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
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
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
