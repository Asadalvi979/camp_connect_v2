import 'package:flutter/material.dart';

import '../preview06a/system.dart';
import 'media.dart';

const campusGroup = 'General Campus';
const joinedGroups = ['Computing Circle', 'Photography Society'];

enum SampleMember {
  student('Maira Khan'),
  alumni('Hassan Ali');

  const SampleMember(this.displayName);
  final String displayName;
}

class FeedItem {
  const FeedItem(
    this.author,
    this.initials,
    this.group,
    this.time,
    this.body, {
    this.media = const [],
    this.notice = false,
    this.owner,
    this.likes = 0,
    this.comments = 0,
  });
  final String author, initials, group, time, body;
  final List<SampleImage> media;
  final bool notice;
  final SampleMember? owner;
  final int likes, comments;
}

const feedItems = [
  FeedItem(
    'Alina Farooq',
    'AF',
    'Computing Circle',
    '32 min',
    'Our team is mapping a step-free route from the courtyard to the library. Here’s our first sketch and a photo from the workshop. Which parts of the route should we check next?',
    media: [SampleImage.sketch, SampleImage.workshop],
    likes: 18,
    comments: 4,
  ),
  FeedItem(
    'Academic Office',
    'AO',
    campusGroup,
    '1 hr',
    'The library reading room will stay open until 7 pm throughout revision week. Bring your campus card for evening entry.',
    notice: true,
  ),
  FeedItem(
    'Maira Khan',
    'MK',
    campusGroup,
    '2 hrs',
    'I’m putting together a small study group for research methods. Is anyone free after Thursday’s lecture?',
    owner: SampleMember.student,
    likes: 5,
    comments: 2,
  ),
  FeedItem(
    'Zoya Ahmed',
    'ZA',
    'Photography Society',
    '3 hrs',
    'Meet us at the library steps on Saturday at 9 am. Bring a phone or a camera. First-timers are welcome.',
    media: [SampleImage.walk],
    likes: 12,
    comments: 3,
  ),
  FeedItem(
    'Hassan Ali',
    'HA',
    'Computing Circle',
    '4 hrs',
    'At our last portfolio review, several students asked how to explain a group project in an interview. Start with one decision you personally made. Describe the constraint, the alternatives you considered and the evidence that helped the team agree.\n\nA short account of how you handled feedback is more useful than a list of technologies. Bring a diagram, a before-and-after example or a test result to the next open hour. We’ll spend ten minutes on each example and leave time for questions.',
    owner: SampleMember.alumni,
    likes: 9,
    comments: 2,
  ),
];

class FeedInteraction {
  bool liked = false, thread = false, expanded = false;
  String? edited;
  final comments = <String>[];
}

class FeedCard extends StatefulWidget {
  const FeedCard(
    this.item, {
    super.key,
    required this.member,
    required this.interaction,
    required this.onDelete,
  });
  final FeedInteraction interaction;
  final FeedItem item;
  final SampleMember member;
  final VoidCallback onDelete;
  @override
  State<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends State<FeedCard> {
  late final editor = TextEditingController();
  @override
  void dispose() {
    editor.dispose();
    super.dispose();
  }

  Future<void> action(String value) async {
    final own = widget.item.owner == widget.member;
    if (!own && value != 'Report') return;
    if (value == 'Edit') {
      var input = widget.interaction.edited ?? widget.item.body;
      final result = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: const Text('Edit post'),
          content: TextFormField(
            initialValue: input,
            onChanged: (v) => input = v,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Post text'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, input.trim()),
              child: const Text('Apply to sample'),
            ),
          ],
        ),
      );
      if (mounted &&
          result != null &&
          (result.isNotEmpty || widget.item.media.isNotEmpty)) {
        setState(() => widget.interaction.edited = result);
      }
    } else {
      final deletion = value == 'Delete';
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: Text(
            deletion ? 'Delete this sample post?' : 'Report this sample post?',
          ),
          content: Text(
            deletion ? 'This removes the post from this review session.' : 'This demonstrates the reporting action. No report is sent to an administrator.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: deletion
                  ? FilledButton.styleFrom(backgroundColor: Journal.error)
                  : null,
              onPressed: () => Navigator.pop(c, true),
              child: Text(deletion ? 'Delete sample' : 'Confirm sample'),
            ),
          ],
        ),
      );
      if (mounted && ok == true) {
        if (deletion) {
          widget.onDelete();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Report reviewed in this sample.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.item, own = p.owner == widget.member;
    final body = widget.interaction.edited ?? p.body, long = body.length > 330;
    return Panel(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Initials(
                p.initials,
                size: 36,
                color: p.notice
                    ? const Color(0xffeee2c4)
                    : const Color(0xffd9e6df),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.author,
                      style: Journal.type(15, weight: FontWeight.w700),
                    ),
                    Text(
                      '${p.group} · ${p.time}',
                      style: Journal.type(12, color: Journal.muted),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Post options for ${p.author}',
                onSelected: action,
                itemBuilder: (_) => [
                  for (final label in own ? ['Edit', 'Delete'] : ['Report'])
                    PopupMenuItem(value: label, child: Text(label)),
                ],
              ),
            ],
          ),
          if (p.notice) ...[
            const SizedBox(height: 8),
            const SmallTitle('Campus notice'),
            Text('Extended library hours', style: Journal.serif(23)),
          ],
          const SizedBox(height: 7),
          Text(
            body,
            maxLines: long && !widget.interaction.expanded ? 4 : null,
            overflow: long && !widget.interaction.expanded
                ? TextOverflow.ellipsis
                : null,
            style: Journal.type(15),
          ),
          if (long)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(
                  () => widget.interaction.expanded =
                      !widget.interaction.expanded,
                ),
                child: Text(
                  widget.interaction.expanded ? 'Read less' : 'Read full post',
                ),
              ),
            ),
          if (p.media.isNotEmpty) ...[
            const SizedBox(height: 10),
            PostMedia(p.media),
          ],
          if (!p.notice) ...[
            const SizedBox(height: 7),
            const Divider(height: 1),
            Wrap(
              spacing: 10,
              children: [
                TextButton.icon(
                  onPressed: () => setState(
                    () => widget.interaction.liked = !widget.interaction.liked,
                  ),
                  icon: Icon(
                    widget.interaction.liked
                        ? Icons.thumb_up
                        : Icons.thumb_up_outlined,
                    size: 17,
                  ),
                  label: Text(
                    '${widget.interaction.liked ? 'Liked' : 'Like'} · ${p.likes + (widget.interaction.liked ? 1 : 0)}',
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(
                    () =>
                        widget.interaction.thread = !widget.interaction.thread,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 17),
                  label: Text(
                    'Comments · ${p.comments + widget.interaction.comments.length}',
                  ),
                ),
              ],
            ),
            if (widget.interaction.thread) ...[
              const Text(
                'Areeba Khan · Thanks for sharing this with the group.',
              ),
              for (final comment in widget.interaction.comments)
                Text('${widget.member.displayName} · $comment'),
              TextField(
                controller: editor,
                decoration: const InputDecoration(labelText: 'Your comment'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    if (editor.text.trim().isNotEmpty) {
                      setState(
                        () =>
                            widget.interaction.comments.add(editor.text.trim()),
                      );
                      editor.clear();
                    }
                  },
                  child: const Text('Add sample comment'),
                ),
              ),
            ],
          ] else
            const SizedBox(height: 10),
        ],
      ),
    );
  }
}
