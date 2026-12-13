import 'package:flutter/material.dart';

import '../features/ui_components.dart';

/// Presentation only. The caller supplies authorized actions and known counts.
class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.author,
    required this.community,
    required this.body,
    this.title = '',
    this.timestamp,
    this.category,
    this.media,
    this.menu,
    this.actions,
    this.discussion,
    this.reactions,
    this.comments,
  });
  final String author, community, body, title;
  final String? timestamp, category;
  final int? reactions, comments;
  final Widget? media, menu, actions, discussion;

  @override
  Widget build(BuildContext context) => Card(
    semanticContainer: false,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MemberAvatar(author),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      author,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      [
                        if (community.isNotEmpty) community,
                        if (category != null && category!.isNotEmpty) category!,
                        if (timestamp?.isNotEmpty == true) timestamp!,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              ?menu,
            ],
          ),
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          if (body.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(body, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ?media,
          if (reactions != null || comments != null)
            Text(
              [
                if (reactions != null) '$reactions helpful',
                if (comments != null) '$comments comments',
              ].join(' · '),
            ),
          if (actions != null) const Divider(),
          ?actions,
          ?discussion,
        ],
      ),
    ),
  );
}
