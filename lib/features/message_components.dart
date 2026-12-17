import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ui_components.dart';

class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.content,
    required this.mine,
    required this.time,
    this.messageId,
    this.showReceipt = true,
    this.grouped = false,
    this.read = false,
    this.delivered = false,
    this.attachment,
    this.onDeleteForMe,
    this.onDeleteForEveryone,
    this.onCopy,
    this.removed = false,
    this.quote,
    this.onReply,
    this.onReport,
  });
  final String content, time;
  final bool mine, read, removed;
  final Widget? quote, attachment;
  final bool delivered;
  final VoidCallback? onDeleteForMe, onDeleteForEveryone, onCopy;
  final VoidCallback? onReply, onReport;

  final String? messageId;
  final bool showReceipt, grouped;
  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  final menu = GlobalKey<PopupMenuButtonState<String>>();
  @override
  Widget build(BuildContext context) {
    final m = widget;
    final dark = m.mine && !m.removed;
    final ink = dark ? Colors.white : CampusColors.ink;
    final muted = dark ? Colors.white70 : campusMuted;
    final status = m.read
        ? 'Read'
        : m.delivered
        ? 'Delivered'
        : 'Sent';
    final actions = <String, VoidCallback?>{
      if (m.onCopy != null) 'Copy': m.onCopy,
      if (!m.removed) 'Reply': m.onReply,
      if (m.onDeleteForMe != null) 'Delete for me': m.onDeleteForMe,
      if (m.onDeleteForEveryone != null)
        'Delete for everyone': m.onDeleteForEveryone,
      if (!m.mine && !m.removed) 'Report message': m.onReport,
    };
    final options = Semantics(
      identifier: m.messageId == null ? null : 'direct-options-${m.messageId}',
      child: PopupMenuButton<String>(
        key: menu,
        tooltip: 'Message options',
        icon: const Icon(Icons.more_horiz, size: 18),
        onSelected: (action) => actions[action]?.call(),
        itemBuilder: (_) => [
          for (final entry in actions.entries)
            PopupMenuItem(
              value: entry.key,
              enabled: entry.value != null,
              child: Text(entry.key),
            ),
        ],
      ),
    );
    final bubble = Flexible(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: dark ? campusPrimary : Colors.white,
          border: dark ? null : Border.all(color: CampusColors.line),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(m.mine ? 14 : 3),
            bottomRight: Radius.circular(m.mine ? 3 : 14),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!m.removed && m.quote != null) m.quote!,
            if (!m.removed && m.attachment != null) m.attachment!,
            if (m.content.isNotEmpty)
              SelectableText(
                m.content,
                semanticsLabel: m.content,
                style: TextStyle(
                  color: ink,
                  height: 1.32,
                  fontStyle: m.removed ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            const SizedBox(height: 3),
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(m.time, style: TextStyle(color: muted, fontSize: 11)),
                if (m.mine && m.showReceipt)
                  Semantics(
                    identifier: m.messageId == null
                        ? null
                        : 'direct-status-${m.messageId}',
                    container: true,
                    label: status,
                    excludeSemantics: true,
                    child: Text(
                      status,
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    return Semantics(
      identifier: m.messageId == null ? null : 'direct-message-${m.messageId}',
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: m.grouped ? 3 : 8),
        child: GestureDetector(
          behavior: HitTestBehavior.deferToChild,
          onLongPress: actions.isEmpty
              ? null
              : () => menu.currentState?.showButtonMenu(),
          onSecondaryTap: actions.isEmpty
              ? null
              : () => menu.currentState?.showButtonMenu(),
          child: Row(
            mainAxisAlignment: m.mine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              if (m.mine && actions.isNotEmpty) options,
              bubble,
              if (!m.mine && actions.isNotEmpty) options,
            ],
          ),
        ),
      ),
    );
  }
}

class MessageQuote extends StatelessWidget {
  const MessageQuote({super.key, required this.author, required this.content});
  final String author, content;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: const BoxDecoration(
      color: CampusColors.background,
      border: Border(left: BorderSide(color: campusPrimary, width: 3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          author,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: campusPrimary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: campusMuted, fontSize: 13),
        ),
      ],
    ),
  );
}

/// An inbox row without ListTile's fixed-height trailing slot.
class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.name,
    required this.role,
    required this.preview,
    required this.time,
    required this.unread,
    required this.onTap,
    this.selected = false,
    this.fullTime,
  });
  final String name, preview, time;
  final String? fullTime;
  final Widget role;
  final int unread;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Ink(
      color: selected ? CampusColors.tint : Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MemberAvatar(name, radius: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: TextStyle(
                              fontWeight: unread > 0
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Tooltip(
                            message: fullTime ?? time,
                            child: Text(
                              time,
                              textAlign: TextAlign.end,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ),
                      ],
                    ),
                    role,
                    const SizedBox(height: 4),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: unread > 0 ? CampusColors.ink : campusMuted,
                        fontWeight: unread > 0
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    if (unread > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Badge(
                          backgroundColor: CampusColors.tint,
                          label: Text(
                            unread > 99 ? '99+ unread' : '$unread unread',
                            style: const TextStyle(
                              color: campusPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.busy,
    required this.pending,
    required this.keyboardOpen,
    required this.onSend,
    this.onAttach,
    this.hasAttachments = false,
  });
  final TextEditingController controller;
  final bool busy, pending, keyboardOpen;
  final VoidCallback onSend;
  final VoidCallback? onAttach;
  final bool hasAttachments;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 8),
    child: Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: CampusColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (onAttach != null)
            IconButton(
              tooltip: 'Attach files',
              icon: const Icon(Icons.attach_file),
              onPressed: busy || pending ? null : onAttach,
            ),
          Expanded(
            child: Focus(
              canRequestFocus: false,
              onKeyEvent: (_, event) {
                final desktop = [
                  TargetPlatform.macOS,
                  TargetPlatform.windows,
                  TargetPlatform.linux,
                ].contains(defaultTargetPlatform);
                if (!desktop ||
                    event.logicalKey != LogicalKeyboardKey.enter ||
                    HardwareKeyboard.instance.isShiftPressed ||
                    !controller.value.composing.isCollapsed) {
                  return KeyEventResult.ignored;
                }
                if (event is KeyDownEvent &&
                    !busy &&
                    (hasAttachments || controller.text.trim().isNotEmpty)) {
                  onSend();
                }
                return KeyEventResult.handled;
              },
              child: TextField(
                controller: controller,
                readOnly: busy || pending,
                minLines: 1,
                maxLines: keyboardOpen ? 2 : 4,
                maxLength: 3000,
                decoration: const InputDecoration(
                  hintText: 'Write a message…',
                  counterText: '',
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, _) => IconButton.filled(
              tooltip: pending && !busy ? 'Retry message' : 'Send message',
              onPressed: busy || (!hasAttachments && value.text.trim().isEmpty)
                  ? null
                  : onSend,
              icon: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(pending ? Icons.refresh : Icons.send_rounded),
            ),
          ),
        ],
      ),
    ),
  );
}
