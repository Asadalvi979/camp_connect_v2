part of 'messaging.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.id});
  final String id;
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with WidgetsBindingObserver {
  final composer = TextEditingController(), scroll = ScrollController();
  final pages = <Fields?>[null], offsets = <double>[0];
  final files = <String>[], names = <String>[];
  final tiles = <String, GlobalKey>{};
  final delivered = <String>{}, read = <String>{};
  final owner = campusReadSession;
  late var stream = watch();
  DraftEditor? draft;
  String? notice, replyId, replyText;
  Timer? typingTimer;
  DateTime? lastTyping;
  bool busy = false, writing = false, restoring = true, allowed = false;
  bool restoreOffset = false;
  bool get valid => mounted && owner != null && owner == campusReadSession;
  bool get active =>
      valid &&
      (ModalRoute.of(context)?.isCurrent ?? false) &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  Stream<Fields> watch() =>
      _watchMessages('directHistory', {'id': widget.id, 'cursor': pages.last});
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    composer.addListener(edited);
    scroll.addListener(checkVisible);
    restore();
  }

  Future<void> restore() async {
    try {
      final d = await DraftEditor.open('directMessage', 'direct-${widget.id}');
      if (!valid) {
        d.dispose();
        return;
      }
      draft = d;
      final f = d.data?.fields;
      if (f != null) {
        composer.text = f['content'] ?? '';
        files.addAll(List<String>.from(f['files'] ?? []));
        names.addAll(List<String>.from(f['fileNames'] ?? []));
        replyId = f['replyTo'];
      }
      if (d.unconfirmed) {
        notice =
            'Sending was interrupted. Retry to check the original receipt.';
      }
    } catch (_) {
      notice = 'Device storage unavailable. Reopen this conversation to retry.';
    }
    restoring = false;
    if (valid) setState(() {});
  }

  Fields fields() => {
    'id': widget.id,
    'content': composer.text,
    'files': List.of(files),
    if (replyId != null) 'replyTo': replyId,
  };
  void save() => draft?.change({...fields(), 'fileNames': List.of(names)});
  void edited() {
    if (restoring || busy || draft?.unconfirmed == true || !valid) return;
    save();
    if (!allowed || !active) return;
    if (composer.text.trim().isEmpty) {
      stopTyping();
      return;
    }
    final now = DateTime.now();
    if (lastTyping == null ||
        now.difference(lastTyping!) >= const Duration(seconds: 2)) {
      writing = true;
      lastTyping = now;
      unawaited(
        campusAction('directTyping', {
          'id': widget.id,
          'typing': true,
        }).catchError((_) {
          return null;
        }),
      );
    }
    typingTimer?.cancel();
    typingTimer = Timer(const Duration(seconds: 3), stopTyping);
  }

  void stopTyping() {
    typingTimer?.cancel();
    if (writing && owner == campusReadSession) {
      unawaited(
        campusAction('directTyping', {
          'id': widget.id,
          'typing': false,
        }).catchError((_) {
          return null;
        }),
      );
    }
    writing = false;
    lastTyping = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      stopTyping();
    } else {
      refreshCampusData();
      checkVisible();
    }
  }

  @override
  void dispose() {
    stopTyping();
    WidgetsBinding.instance.removeObserver(this);
    composer.dispose();
    scroll.dispose();
    final d = draft;
    if (d != null) {
      unawaited(d.flush().catchError((_) {}).whenComplete(d.dispose));
    }
    super.dispose();
  }

  Future<void> command(String action, Fields data) async {
    try {
      await campusAction(action, {'id': widget.id, ...data});
      if (valid) refreshCampusData();
    } catch (e) {
      if (valid) {
        setState(
          () => notice = e is CampusException
              ? e.message
              : 'Unable to complete the action.',
        );
      }
    }
  }

  Future<void> submit() async {
    final d = draft;
    if (d == null || busy || !allowed) return;
    setState(() {
      busy = true;
      notice = 'Sending…';
    });
    stopTyping();
    try {
      if (!d.unconfirmed) save();
      await d.submit((_) => fields());
      if (!valid) return;
      composer.clear();
      files.clear();
      names.clear();
      replyId = null;
      replyText = null;
      notice = null;
      refreshCampusData();
    } catch (e) {
      if (valid) {
        notice = d.unconfirmed
            ? 'Sending is unconfirmed. Retry to check the original receipt.'
            : e is CampusException
            ? e.message
            : 'Unable to send. Your draft is saved.';
      }
    } finally {
      if (valid) setState(() => busy = false);
    }
  }

  Future<void> attach() async {
    if (!allowed || busy) return;
    setState(() => busy = true);
    try {
      final chosen = await openFiles(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Private attachments',
            extensions: ['jpeg', 'jpg', 'png', 'pdf', 'docx', 'pptx', 'xlsx'],
          ),
        ],
      );
      if (chosen.length + files.length > 5) {
        throw const FormatException('Choose up to five files.');
      }
      for (final item in chosen) {
        if (!valid) return;
        final size = await item.length();
        if (size == 0 || size > 2000000) {
          throw const FormatException(
            'Each attachment must be between 1 byte and 2 MB.',
          );
        }
        final bytes = await item.readAsBytes();
        if (!valid) return;
        setState(() => notice = 'Uploading ${item.name}…');
        final stage = await campusAction('stageDirectFile', {
          'id': widget.id,
          'filename': item.name,
          'size': size,
          'digest': checksum(bytes),
        });
        if (!valid) return;
        await campusClient.storage
            .from('direct-files')
            .uploadBinary(
              stage['path'],
              bytes,
              fileOptions: FileOptions(contentType: stage['mime']),
            );
        if (!valid) return;
        files.add(stage['id']);
        names.add(item.name);
        save();
      }
      notice = null;
    } catch (e) {
      if (valid) {
        notice = e is FormatException
            ? e.message
            : e is CampusException
            ? e.message
            : 'Upload unavailable. Select the file again.';
      }
    } finally {
      if (valid) setState(() => busy = false);
    }
  }

  Future<bool> confirm(String title, String description) async =>
      await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(title),
              content: Text(description),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Confirm'),
                ),
              ],
            ),
          ) ==
          true &&
      valid;
  Future<void> remove(Fields m, bool everyone) async {
    if (await confirm(
      everyone ? 'Delete for everyone?' : 'Delete for me?',
      everyone
          ? 'The message and its attachments will be removed from this conversation.'
          : 'This removes the message from your own devices.',
    )) {
      await command('deleteDirectMessage', {
        'messageId': m['id'],
        'scope': everyone ? 'everyone' : 'me',
      });
    }
  }

  Future<void> report(Fields m) async {
    final body = m['body'] as String;
    var includeText = false;
    String? reason;
    var description = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Report message'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Your report identifies this message.'),
              if (body.isNotEmpty) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: includeText,
                  onChanged: (v) => update(() => includeText = v ?? false),
                  title: const Text('Include this message text as evidence'),
                ),
                if (includeText) Text(body),
              ],
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Reason'),
                isExpanded: true,
                items: [
                  for (final name in const [
                    'Harassment or abuse',
                    'Spam or misleading content',
                    'Inappropriate content',
                  ])
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (value) => update(() => reason = value),
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Description (optional)'),
                maxLength: 2000,
                maxLines: 3,
                onChanged: (value) => description = value,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: reason == null ? null : () => Navigator.pop(context, true),
              child: const Text('Submit report'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !valid) return;
    await command('reportMessage', {
      'messageId': m['id'],
      'reason': reason,
      if (includeText) 'evidence': body,
      if (description.trim().isNotEmpty) 'description': description.trim(),
    });
  }

  Future<void> acknowledge(List<String> tokens, String state) async {
    if (!valid || tokens.isEmpty || !allowed) return;
    final seen = state == 'Read' ? read : delivered;
    final pending = tokens.where(seen.add).toList();
    if (pending.isEmpty) return;
    try {
      await campusAction('markConversationRead', {
        'id': widget.id,
        'state': state,
        'tokens': pending,
      });
    } catch (_) {
      seen.removeAll(pending);
    }
  }

  void checkVisible() {
    if (!valid || !active || !allowed || !scroll.hasClients) return;
    final visible = <String>[];
    for (final entry in tiles.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) continue;
      final bounds = MatrixUtils.transformRect(
        box.getTransformTo(viewport),
        box.paintBounds,
      );
      if (bounds.overlaps(viewport.paintBounds)) visible.add(entry.key);
    }
    unawaited(acknowledge(visible, 'Read'));
  }

  Future<void> fileAction(Fields m, Fields f, bool preview) async {
    try {
      if (preview) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                DirectPreview(pair: widget.id, message: m['id'], file: f),
          ),
        );
        return;
      }
      final bytes = await campusAction('directFileDelivery', {
        'id': widget.id,
        'messageId': m['id'],
        'fileId': f['id'],
      });
      if (!mounted || !valid) return;
      if (bytes is! Uint8List ||
          bytes.length != f['size'] ||
          checksum(bytes) != f['digest']) {
        throw const FormatException();
      }
      await exportDocument(
        f['name'],
        documentMime[f['format']] ??
            (f['format'] == 'png' ? 'image/png' : 'image/jpeg'),
        bytes,
      );
    } catch (_) {
      if (valid) setState(() => notice = 'This attachment is unavailable.');
    }
  }

  void page(Fields? cursor, {bool latest = false}) {
    stopTyping();
    final offset = scroll.hasClients ? scroll.offset : 0.0;
    if (latest) {
      pages
        ..clear()
        ..add(null);
      offsets
        ..clear()
        ..add(0);
    } else if (cursor != null) {
      offsets[offsets.length - 1] = offset;
      pages.add(cursor);
      offsets.add(0);
    } else if (pages.length > 1) {
      pages.removeLast();
      offsets.removeLast();
    }
    restoreOffset = true;
    tiles.clear();
    setState(() => stream = watch());
  }

  Widget history(Fields result) {
    final entries = List<Fields>.from(
      (result['rows'] as List).map((v) => Fields.from(v as Map)),
    );
    final tokens = [
      for (final m in entries)
        if (m['ack'] is String) m['ack'] as String,
    ];
    tiles.removeWhere((k, v) => !tokens.contains(k));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!valid) return;
      if (restoreOffset && scroll.hasClients) {
        restoreOffset = false;
        scroll.jumpTo(offsets.last.clamp(0, scroll.position.maxScrollExtent));
      }
      if (allowed) unawaited(acknowledge(tokens, 'Delivered'));
      checkVisible();
    });
    if (entries.isEmpty) return const Center(child: Text('No messages yet.'));
    return ListView.builder(
      controller: scroll,
      reverse: true,
      padding: const EdgeInsets.all(12),
      itemCount: entries.length,
      itemBuilder: (c, i) {
        final m = entries[i],
            key = m['ack'] as String?,
            removed = m['removed'] == true;
        final day = _time(m['stamp']).split(' · ').first;
        return Column(
          key: key == null
              ? ValueKey(m['id'])
              : tiles.putIfAbsent(key, GlobalKey.new),
          children: [
            if (i == entries.length - 1 ||
                _time(entries[i + 1]['stamp']).split(' · ').first != day)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(day),
              ),
            MessageBubble(
              content: removed ? 'Message deleted' : m['body'],
              mine: m['own'],
              read: m['read'],
              delivered: m['delivered'],
              removed: removed,
              time: _time(m['stamp']).split(' · ').last,
              quote: m['quote'] == null
                  ? null
                  : MessageQuote(author: 'In reply to', content: m['quote']),
              onCopy: removed
                  ? null
                  : () => Clipboard.setData(ClipboardData(text: m['body'])),
              onReply: allowed && !removed
                  ? () => setState(() {
                      replyId = m['id'];
                      replyText = m['body'];
                      save();
                    })
                  : null,
              onDeleteForMe: () => remove(m, false),
              onDeleteForEveryone: m['deletable'] == true
                  ? () => remove(m, true)
                  : null,
              onReport: () => report(m),
              attachment: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final f in m['files'])
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f['name']),
                            Text(
                              '${f['format'].toString().toUpperCase()} · ${(f['size'] / 1000).toStringAsFixed(1)} kB',
                            ),
                            Wrap(
                              children: [
                                if ([
                                  'pdf',
                                  'jpg',
                                  'jpeg',
                                  'png',
                                ].contains(f['format']))
                                  TextButton(
                                    onPressed: () =>
                                        fileAction(m, Fields.from(f), true),
                                    child: const Text('Preview'),
                                  ),
                                TextButton(
                                  onPressed: () =>
                                      fileAction(m, Fields.from(f), false),
                                  child: const Text('Download'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Fields>(
    key: ObjectKey(stream),
    stream: stream,
    builder: (c, s) {
      final data = s.data;
      allowed =
          valid && !s.hasError && data?['conversation']?['canSend'] == true;
      if (!valid || s.hasError || data == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Conversation')),
          body: Center(
            child: s.hasError || !valid
                ? CampusNotice(
                    'Conversation unavailable. Check your connection and access.',
                    action: TextButton(
                      onPressed: () => setState(() => stream = watch()),
                      child: const Text('Retry'),
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      }
      final a = Fields.from(data['conversation']),
          pending = a['state'] == 'Pending',
          blocked = a['blocked'] == true;
      final thread = Column(
        children: [
          if (a['intro'] != null && !a['granted'])
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    a['incoming'] ? 'Incoming request' : 'Outgoing request',
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                  Text('${a['state']} · ${_time(a['requestedAt'])}'),
                  const SizedBox(height: 12),
                  SelectableText(a['intro'], semanticsLabel: a['intro']),
                  const SizedBox(height: 16),
                  if (pending && !blocked && a['available'])
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final action
                            in a['incoming'] == true
                                ? ['accept', 'reject']
                                : ['withdraw'])
                          OutlinedButton(
                            onPressed: () => command('respondMessageRequest', {
                              'decision': action,
                              'requestId': a['requestId'],
                            }),
                            child: Text(
                              {
                                'accept': 'Accept request',
                                'reject': 'Reject request',
                                'withdraw': 'Withdraw request',
                              }[action]!,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            )
          else
            Expanded(child: history(data)),
          if (a['granted'] && (data['cursor'] != null || pages.length > 1))
            Wrap(
              children: [
                if (data['cursor'] != null)
                  TextButton(
                    onPressed: () => page(Fields.from(data['cursor'])),
                    child: const Text('Older messages'),
                  ),
                if (pages.length > 1)
                  TextButton(
                    onPressed: () => page(null),
                    child: const Text('Newer messages'),
                  ),
                if (pages.length > 1)
                  TextButton(
                    onPressed: () => page(null, latest: true),
                    child: const Text('Latest messages'),
                  ),
              ],
            ),
          if (blocked || !a['available'])
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                blocked
                    ? 'Communication is blocked.'
                    : 'This member is unavailable.',
              ),
            ),
          if (notice != null)
            Padding(padding: const EdgeInsets.all(6), child: Text(notice!)),
          if (allowed) ...[
            _TypingLabel(milliseconds: data['typingMs'] ?? 0, received: data),
            if (replyId != null)
              ListTile(
                dense: true,
                title: Text(
                  replyText ?? 'Reply to selected message',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: 'Cancel reply',
                  onPressed: () => setState(() {
                    replyId = null;
                    replyText = null;
                    save();
                  }),
                  icon: const Icon(Icons.close),
                ),
              ),
            if (names.isNotEmpty)
              Wrap(
                children: [
                  for (var i = 0; i < names.length; i++)
                    InputChip(
                      label: Text(names[i]),
                      onDeleted: busy || draft?.unconfirmed == true
                          ? null
                          : () => setState(() {
                              names.removeAt(i);
                              files.removeAt(i);
                              save();
                            }),
                    ),
                ],
              ),
            ChatComposer(
              controller: composer,
              busy: busy || draft == null,
              pending: draft?.unconfirmed ?? false,
              hasAttachments: files.isNotEmpty,
              keyboardOpen: MediaQuery.viewInsetsOf(c).bottom > 0,
              onSend: submit,
              onAttach: attach,
            ),
          ],
        ],
      );
      return Scaffold(
        appBar: AppBar(
          title: Text(a['name'], maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Conversation actions',
              onSelected: (v) async {
                if (v == 'profile') {
                  await Navigator.push(
                    c,
                    MaterialPageRoute(
                      builder: (_) =>
                          PublicMemberProfile(member: {'id': a['peer']}),
                    ),
                  );
                } else if (await confirm(
                  a['ownBlock'] ? 'Unblock this member?' : 'Block this member?',
                  a['ownBlock']
                      ? 'Previous permissions will be checked again.'
                      : 'New contact stops. Your conversation history stays available.',
                )) {
                  await command('setConversationBlock', {
                    'blocked': !a['ownBlock'],
                  });
                }
              },
              itemBuilder: (_) => [
                if (a['available'])
                  const PopupMenuItem(
                    value: 'profile',
                    child: Text('View profile'),
                  ),
                PopupMenuItem(
                  value: 'block',
                  child: Text(a['ownBlock'] ? 'Unblock' : 'Block'),
                ),
              ],
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (c, box) => Row(
            children: [
              if (box.maxWidth >= 1100) ...[
                SizedBox(
                  width: 350,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: MessagesWorkspace(
                      selectedId: widget.id,
                      onOpen: (id) {
                        if (id != widget.id) {
                          Navigator.pushReplacement(
                            c,
                            MaterialPageRoute(
                              builder: (_) => ConversationScreen(id: id),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: thread),
            ],
          ),
        ),
      );
    },
  );
}

class _TypingLabel extends StatefulWidget {
  const _TypingLabel({required this.milliseconds, required this.received});
  final int milliseconds;
  final Object received;
  @override
  State<_TypingLabel> createState() => _TypingLabelState();
}

class _TypingLabelState extends State<_TypingLabel> {
  Timer? timer;
  bool visible = false;
  void renew() {
    timer?.cancel();
    visible = widget.milliseconds > 0;
    if (visible) {
      timer = Timer(Duration(milliseconds: widget.milliseconds), () {
        if (mounted) setState(() => visible = false);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    renew();
  }

  @override
  void didUpdateWidget(_TypingLabel old) {
    super.didUpdateWidget(old);
    if (!identical(old.received, widget.received)) renew();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => visible
      ? const Align(
          alignment: Alignment.centerLeft,
          child: Padding(padding: EdgeInsets.all(8), child: Text('Typing…')),
        )
      : const SizedBox.shrink();
}
