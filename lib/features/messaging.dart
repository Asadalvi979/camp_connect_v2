import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'ui_components.dart';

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
  const ConversationContactRole({super.key, required this.id});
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
    builder: (context, snapshot) => Text(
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
        stream: FirebaseFirestore.instance
            .collection('conversations')
            .where('participants', arrayContains: uid)
            .orderBy('updatedAt', descending: true)
            .limit(limit)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const EmptyPanel(
              'Unable to load messages',
              'Check your connection and try again.',
            );
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final docs = snapshot.data!.docs.where((doc) {
            final d = doc.data(),
                peer = (d['participants'] as List).firstWhere((v) => v != uid);
            final unread =
                (d['incomingTotals'][uid] ?? 0) - (d['readTotals'][uid] ?? 0);
            final blocked = (d['blockedBy'] as Map).values.any(
              (v) => v == true,
            );
            return (d['names'][peer] as String).toLowerCase().contains(
                  search.toLowerCase(),
                ) &&
                (filter == 'All' ||
                    filter == 'Unread' && unread > 0 ||
                    filter == 'Requests' && d['status'] != 'Accepted' ||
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
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: MemberAvatar(name),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ConversationContactRole(
                              key: ValueKey(doc.id),
                              id: doc.id,
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                        subtitle: Text(
                          d['status'] == 'Accepted'
                              ? (d['lastMessage'] == ''
                                    ? 'Say hello to your campus connection'
                                    : d['lastMessage'])
                              : '${d['status']} · ${d['requesterId'] == uid ? 'Sent request' : 'Received request'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              campusTime(d['updatedAt']),
                              style: const TextStyle(
                                fontSize: 10,
                                color: campusMuted,
                              ),
                            ),
                            if (unread > 0) StatusPill('$unread new'),
                          ],
                        ),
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
                      ),
                    );
                  },
                ),
              if (snapshot.data!.docs.length == limit)
                TextButton(
                  onPressed: () => setState(() => limit += 30),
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

class _ConversationScreenState extends State<ConversationScreen> {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final composer = TextEditingController();
  String? error, operationId, pendingText;
  bool busy = false;
  int limit = 40, marked = 0;
  @override
  void dispose() {
    composer.dispose();
    super.dispose();
  }

  Future<bool> call(String name, Map<String, dynamic> fields) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await messageCall(name, {'id': widget.id, ...fields});
      return true;
    } catch (e) {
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
    if (seen <= marked) return;
    marked = seen;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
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

  Widget messages() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('conversations/${widget.id}/messages')
        .orderBy('sequence', descending: true)
        .limit(limit)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const EmptyPanel(
          'Messages unavailable',
          'Check your connection and try again.',
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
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
      return ListView.builder(
        reverse: true,
        padding: const EdgeInsets.all(20),
        itemCount: docs.length + 1,
        itemBuilder: (context, index) {
          if (index == docs.length) {
            return docs.length == limit
                ? TextButton(
                    onPressed: () => setState(() => limit += 40),
                    child: const Text('Load earlier messages'),
                  )
                : const SizedBox(height: 8);
          }
          final doc = docs[index], d = doc.data(), mine = d['senderId'] == uid;
          return Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width < 600 ? 290 : 500,
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 12),
                decoration: BoxDecoration(
                  color: mine ? CampusColors.tint : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: CampusColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: SelectableText(
                            d['content'],
                            style: const TextStyle(height: 1.5),
                          ),
                        ),
                        if (!mine && d['removed'] != true)
                          IconButton(
                            tooltip: 'Report message',
                            visualDensity: VisualDensity.compact,
                            iconSize: 16,
                            onPressed: busy ? null : () => report(doc.id),
                            icon: const Icon(Icons.more_horiz),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      campusTime(d['createdAt']),
                      style: const TextStyle(fontSize: 10, color: campusMuted),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    stream: FirebaseFirestore.instance
        .doc('conversations/${widget.id}')
        .snapshots(),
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
                                : 'Choose whether to start this conversation.',
                          ),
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
                    Expanded(child: messages()),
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
                                readOnly: busy,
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
                              tooltip: 'Send message',
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final content = composer.text.trim();
                                      if (content.isEmpty) return;
                                      if (pendingText != content) {
                                        operationId = FirebaseFirestore.instance
                                            .collection('operations')
                                            .doc()
                                            .id;
                                        pendingText = content;
                                      }
                                      if (await call('sendMessage', {
                                            'content': content,
                                            'operationId': operationId,
                                          }) &&
                                          mounted) {
                                        composer.clear();
                                        pendingText = null;
                                        operationId = null;
                                      }
                                    },
                              icon: const Icon(Icons.send_outlined),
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
