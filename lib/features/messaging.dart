import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../backend/authorized_refresh.dart';
import '../backend/campus_backend.dart';
import '../local/draft_editor.dart';
import '../local/store.dart';
import 'academic_document.dart';
import 'direct_preview.dart';
import 'ui_components.dart';
import 'message_components.dart';
import 'people_directory.dart';

part 'direct_thread.dart';

Future<dynamic> messageCall(String name, Map<String, dynamic> data) async =>
    (await campusAction(name, data));
Future<void> openMemberChat(
  BuildContext context,
  String peerId, {
  String intro = '',
  DraftEditor? requestDraft,
}) async {
  try {
    final owner = campusReadSession;
    String id;
    if (intro.trim().isEmpty && requestDraft?.unconfirmed != true) {
      id = (await messageCall('openConversation', {'peerId': peerId}))['id'];
    } else {
      final editor =
          requestDraft ??
          await DraftEditor.open('directRequest', 'direct-request-$peerId');
      try {
        final payload = <String, dynamic>{'peerId': peerId, 'intro': intro};
        if (!editor.unconfirmed) editor.change(payload);
        await editor.submit((_) => payload);
        id = editor.confirmedId!;
      } finally {
        if (requestDraft == null) editor.dispose();
      }
    }
    if (owner == null || owner != campusReadSession) return;
    if (context.mounted) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ConversationScreen(id: id)));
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
  final owner = campusReadSession;
  DraftEditor? requestDraft;

  Future<void> selectRecipient(Map<String, dynamic>? next) async {
    if (requestDraft?.dirty == true) await requestDraft!.flush();
    if (!mounted || owner != campusReadSession) return;
    requestDraft?.dispose();
    requestDraft = null;
    intro.clear();
    setState(() {
      recipient = next;
      error = null;
    });
    if (next == null) return;
    try {
      final d = await DraftEditor.open(
        'directRequest',
        'direct-request-${next['id']}',
      );
      if (!mounted || owner != campusReadSession || recipient != next) {
        d.dispose();
        return;
      }
      setState(() {
        requestDraft = d;
        intro.text = d.data?.fields['intro'] ?? '';
      });
    } catch (_) {
      if (mounted && owner == campusReadSession && recipient == next) {
        setState(() => error = 'Unable to open your introduction draft.');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.peer == null) {
      load();
    } else {
      selectRecipient(widget.peer);
    }
  }

  @override
  void dispose() {
    requestDraft?.dispose();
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
      if (mounted && owner == campusReadSession) {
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
    if (owner == null || owner != campusReadSession) {
      return const SizedBox.shrink();
    }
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
                              onTap: () => selectRecipient(m),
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
                                  : () => selectRecipient(null),
                            )
                          : null,
                    ),
                  ),
                  TextField(
                    controller: intro,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    enabled:
                        !busy &&
                        requestDraft != null &&
                        !requestDraft!.unconfirmed,
                    onChanged: (value) => requestDraft?.change({
                      'peerId': person['id'],
                      'intro': value,
                    }),
                    decoration: const InputDecoration(
                      labelText: 'Introduction',
                      alignLabelWithHint: true,
                      hintText: 'What would you like to talk about?',
                    ),
                  ),
                  if (error != null)
                    CampusNotice(
                      error!,
                      action: TextButton(
                        onPressed: () => selectRecipient(person),
                        child: const Text('Retry'),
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
                      onPressed: busy || requestDraft == null
                          ? null
                          : () async {
                              setState(() => busy = true);
                              await openMemberChat(
                                context,
                                person['id'],
                                intro: intro.text.trim(),
                                requestDraft: requestDraft,
                              );
                              if (mounted && owner == campusReadSession) {
                                setState(() {
                                  busy = false;
                                  if (requestDraft?.confirmedId != null) {
                                    intro.clear();
                                  }
                                });
                              }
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

Stream<Fields> _watchMessages(String name, Fields data) => authorizedSnapshots(
  read: () async => Fields.from(await campusAction(name, data)),
  changes: communityAccessChanges('conversations'),
  session: () => campusReadSession,
);

String _time(dynamic value) {
  if (value == null) return '';
  final d = DateTime.parse(value.toString()).toLocal();
  return '${d.day}/${d.month}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class MessagesWorkspace extends StatefulWidget {
  const MessagesWorkspace({
    super.key,
    this.showRequests = false,
    this.selectedId,
    this.onOpen,
  });
  final bool showRequests;
  final String? selectedId;
  final ValueChanged<String>? onOpen;
  @override
  State<MessagesWorkspace> createState() => _MessagesWorkspaceState();
}

class _MessagesWorkspaceState extends State<MessagesWorkspace> {
  final search = TextEditingController();
  late String filter = widget.showRequests ? 'Requests' : 'All';
  final pages = <Fields?>[null];
  Timer? debounce;
  late var stream = watch();
  Stream<Fields> watch() => _watchMessages('listDirectConversations', {
    'term': search.text.trim(),
    'filter': filter,
    'cursor': pages.last,
  });
  void update({bool reset = false}) {
    if (reset) {
      pages
        ..clear()
        ..add(null);
    }
    setState(() => stream = watch());
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Inbox', style: Theme.of(context).textTheme.headlineMedium),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewMessageScreen()),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('New message'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: search,
        maxLength: 150,
        decoration: const InputDecoration(
          labelText: 'Search conversations by name',
          prefixIcon: Icon(Icons.search),
          counterText: '',
        ),
        onChanged: (_) {
          debounce?.cancel();
          debounce = Timer(
            const Duration(milliseconds: 220),
            () => update(reset: true),
          );
        },
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        children: [
          for (final f in ['All', 'Unread', 'Requests', 'Blocked'])
            FilterChip(
              label: Text(f),
              selected: f == filter,
              onSelected: (_) {
                filter = f;
                update(reset: true);
              },
            ),
        ],
      ),
      const SizedBox(height: 12),
      StreamBuilder<Fields>(
        key: ObjectKey(stream),
        stream: stream,
        builder: (context, s) {
          if (s.hasError) {
            return CampusNotice(
              'Inbox unavailable.',
              action: TextButton(onPressed: update, child: const Text('Retry')),
            );
          }
          if (!s.hasData) return const LinearProgressIndicator();
          final rows = s.data!['rows'] as List;
          return Column(
            children: [
              if (rows.isEmpty)
                EmptyPanel(
                  search.text.isNotEmpty
                      ? 'No matching members'
                      : filter == 'All'
                      ? 'Your inbox is empty'
                      : 'No ${filter.toLowerCase()} conversations',
                  filter == 'All'
                      ? 'Choose New message to contact a campus member.'
                      : 'Conversations appear here when their status changes.',
                ),
              for (final r in rows)
                ConversationTile(
                  name: r['name'],
                  role: Text(
                    [
                      if ((r['role'] as String).isNotEmpty) r['role'],
                      if (r['blocked'] == true)
                        'Blocked'
                      else if (!r['available'])
                        'Unavailable'
                      else if (!r['granted'] && r['state'] != null)
                        r['state'] == 'Pending'
                            ? (r['incoming']
                                  ? 'Incoming request'
                                  : 'Outgoing request')
                            : r['state'],
                    ].join(' · '),
                  ),
                  preview: r['preview'],
                  time: _time(r['stamp']),
                  unread: r['unread'],
                  selected: r['id'] == widget.selectedId,
                  onTap: () => widget.onOpen != null
                      ? widget.onOpen!(r['id'])
                      : Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ConversationScreen(id: r['id']),
                          ),
                        ),
                ),
              Wrap(
                children: [
                  if (pages.length > 1)
                    TextButton(
                      onPressed: () {
                        pages.removeLast();
                        update();
                      },
                      child: const Text('Previous conversations'),
                    ),
                  if (s.data!['cursor'] != null)
                    TextButton(
                      onPressed: () {
                        pages.add(Fields.from(s.data!['cursor']));
                        update();
                      },
                      child: const Text('More conversations'),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ],
  );
}

class MessageNavigationIcon extends StatefulWidget {
  const MessageNavigationIcon(this.icon, {super.key});
  final IconData icon;
  @override
  State<MessageNavigationIcon> createState() => _MessageNavigationIconState();
}

class _MessageNavigationIconState extends State<MessageNavigationIcon> {
  late final stream = _watchMessages('directUnread', {});
  @override
  Widget build(BuildContext context) => StreamBuilder<Fields>(
    stream: stream,
    builder: (c, s) {
      final n = s.hasError ? 0 : (s.data?['unread'] as int? ?? 0);
      return Badge(
        isLabelVisible: n > 0,
        label: Text(n > 99 ? '99+' : '$n'),
        child: Icon(
          widget.icon,
          semanticLabel: n > 0 ? '$n unread messages' : null,
        ),
      );
    },
  );
}
