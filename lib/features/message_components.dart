import 'package:flutter/material.dart';

import 'ui_components.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.content,
    required this.mine,
    required this.time,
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

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Container(
        margin: EdgeInsets.only(
          bottom: 12,
          left: mine ? 32 : 0,
          right: mine ? 0 : 32,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: mine && !removed ? campusPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: Border.all(color: CampusColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (quote != null && !removed) quote!,
            if (attachment != null && !removed) attachment!,
            if (content.isNotEmpty)
              SelectableText(
                content,
                semanticsLabel: content,
                style: TextStyle(
                  height: 1.5,
                  color: removed
                      ? campusMuted
                      : mine
                      ? Colors.white
                      : CampusColors.ink,
                  fontStyle: removed ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 12,
                    color: mine && !removed ? Colors.white : campusMuted,
                  ),
                ),
                if (mine)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        read ? Icons.done_all : Icons.check,
                        size: 15,
                        color: removed ? campusMuted : Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        read
                            ? 'Read'
                            : delivered
                            ? 'Delivered'
                            : 'Sent',
                        style: TextStyle(
                          fontSize: 11,
                          color: removed ? campusMuted : Colors.white,
                        ),
                      ),
                    ],
                  ),
                if (!removed || onDeleteForMe != null)
                  PopupMenuButton<String>(
                    tooltip: 'Message options',
                    iconColor: mine ? Colors.white : campusMuted,
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    onSelected: (action) {
                      if (action == 'hide') {
                        onDeleteForMe?.call();
                      } else if (action == 'remove') {
                        onDeleteForEveryone?.call();
                      } else if (action == 'copy') {
                        onCopy?.call();
                      } else if (action == 'reply') {
                        onReply?.call();
                      } else {
                        onReport?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      if (onCopy != null)
                        const PopupMenuItem(value: 'copy', child: Text('Copy')),
                      if (onDeleteForMe != null)
                        const PopupMenuItem(
                          value: 'hide',
                          child: Text('Delete for me'),
                        ),
                      if (onDeleteForEveryone != null)
                        const PopupMenuItem(
                          value: 'remove',
                          child: Text('Delete for everyone'),
                        ),
                      if (!removed)
                        PopupMenuItem(
                          value: 'reply',
                          enabled: onReply != null,
                          child: const Text('Reply'),
                        ),
                      if (!mine && !removed)
                        PopupMenuItem(
                          value: 'report',
                          enabled: onReport != null,
                          child: const Text('Report message'),
                        ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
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
  });
  final String name, preview, time;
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MemberAvatar(name, radius: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            fontWeight: unread > 0
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          time,
                          style: Theme.of(context).textTheme.bodySmall,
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
                        child: Text(
                          unread > 99 ? '99+ unread' : '$unread unread',
                          style: const TextStyle(
                            color: campusPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: campusMuted),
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
          const SizedBox(width: 10),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, _) => IconButton.filled(
              tooltip: pending && !busy ? 'Retry message' : 'Send message',
              onPressed: busy || (!hasAttachments && value.text.trim().isEmpty)
                  ? null
                  : onSend,
              icon: busy && pending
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
