import 'package:flutter/material.dart';

import 'ui_components.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.content,
    required this.mine,
    required this.time,
    this.read = false,
    this.removed = false,
    this.quote,
    this.onReply,
    this.onReport,
  });
  final String content, time;
  final bool mine, read, removed;
  final Widget? quote;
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
          color: mine ? CampusColors.tint : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CampusColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (quote != null && !removed) quote!,
            SelectableText(
              content,
              style: TextStyle(
                height: 1.5,
                color: removed ? campusMuted : CampusColors.ink,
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
                  style: const TextStyle(fontSize: 11, color: campusMuted),
                ),
                if (mine)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        read ? Icons.done_all : Icons.check,
                        size: 15,
                        color: read ? campusPrimary : campusMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        read ? 'Read' : 'Sent',
                        style: TextStyle(
                          fontSize: 11,
                          color: read ? campusPrimary : campusMuted,
                        ),
                      ),
                    ],
                  ),
                if (!removed)
                  PopupMenuButton<String>(
                    tooltip: 'Message options',
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    onSelected: (action) {
                      if (action == 'reply') {
                        onReply?.call();
                      } else {
                        onReport?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'reply',
                        enabled: onReply != null,
                        child: const Text('Reply'),
                      ),
                      if (!mine)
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
  });
  final String name, preview, time;
  final Widget role;
  final int unread;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    color: unread > 0 ? CampusColors.tint : Colors.white,
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MemberAvatar(name, radius: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    role,
                    const SizedBox(height: 8),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: campusMuted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 11,
                            color: campusMuted,
                          ),
                        ),
                        if (unread > 0)
                          StatusPill(
                            unread > 99 ? '99+ unread' : '$unread unread',
                          ),
                      ],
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
