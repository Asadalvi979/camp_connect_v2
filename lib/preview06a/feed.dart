import 'package:flutter/material.dart';

import 'poster.dart';
import 'system.dart';

typedef OpenItem = void Function(String);

class SamplePost {
  const SamplePost(
    this.name,
    this.initials,
    this.group,
    this.time,
    this.body,
    this.likes,
    this.comments, {
    this.album = false,
    this.announcement = false,
    this.alumni = false,
  });
  final String name, initials, group, time, body;
  final int likes, comments;
  final bool album, announcement, alumni;
}

const samplePosts = [
  SamplePost(
    'Zoya Ahmed',
    'ZA',
    'Photography Society',
    '32 min ago',
    'A few of us are meeting at the library steps tomorrow at 9 am for a campus photo walk. Bring your phone or camera. First-timers are welcome.',
    18,
    4,
    album: true,
  ),
  SamplePost(
    'Academic Office',
    'AO',
    'General Campus',
    '1 hr ago',
    'The library reading room will stay open until 7 pm during revision week. Bring your student or alumni card for entry.',
    0,
    0,
    announcement: true,
  ),
  SamplePost(
    'Omar Farooq',
    'OF',
    'Computing Circle',
    '2 hrs ago',
    'I have two openings for a portfolio review on Friday. Share a project you want feedback on in our next mentorship session.',
    9,
    2,
    alumni: true,
  ),
  SamplePost(
    'Sara Mir',
    'SM',
    'General Campus',
    '3 hrs ago',
    'Has anyone found a quiet spot for group revision after the afternoon lectures? Our study group is looking for a room near the library.',
    5,
    1,
  ),
];

class PostCard extends StatefulWidget {
  const PostCard(this.post, {super.key, required this.open});
  final SamplePost post;
  final OpenItem open;
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  int index = 0;
  bool liked = false, saved = false, thread = false;
  final pages = PageController();
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void turn(int to) {
    if (MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(to);
    } else {
      pages.animateToPage(
        to,
        duration: Journal.settle,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 0),
            child: Row(
              children: [
                Initials(
                  p.initials,
                  color: p.announcement
                      ? const Color(0xffede0bd)
                      : p.alumni
                      ? const Color(0xffd5e2ec)
                      : const Color(0xffd8e3d8),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: Journal.type(15, weight: FontWeight.w700),
                      ),
                      Text(
                        '${p.group} · ${p.time}',
                        style: Journal.type(12, color: Journal.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: saved
                      ? 'Remove saved preview post'
                      : 'Save preview post',
                  isSelected: saved,
                  icon: const Icon(Icons.bookmark_border, size: 20),
                  selectedIcon: const Icon(Icons.bookmark, size: 20),
                  onPressed: () => setState(() => saved = !saved),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.announcement) ...[
                  const SmallTitle('Announcement'),
                  const SizedBox(height: 5),
                  Text('Extended library hours', style: Journal.serif(23)),
                  const SizedBox(height: 7),
                ],
                Text(p.body, style: Journal.type(15)),
              ],
            ),
          ),
          if (p.album)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 2.60,
                    child: PageView(
                      controller: pages,
                      onPageChanged: (i) => setState(() => index = i),
                      children: [
                        const WalkPrint(),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Image.asset(
                            'assets/images/home-study.webp',
                            fit: BoxFit.cover,
                            alignment: const Alignment(0, -.28),
                            semanticLabel: 'Illustrative photo of a group discussing work around a table',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.collections_outlined,
                          size: 15,
                          color: Journal.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${index + 1} of 2  ·  ${index == 0 ? 'Walk invitation' : 'Workshop discussion'}',
                            style: Journal.type(12, color: Journal.muted),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Previous image',
                          onPressed: index == 0 ? null : () => turn(0),
                          icon: const Icon(Icons.chevron_left, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Next image',
                          onPressed: index == 1 ? null : () => turn(1),
                          icon: const Icon(Icons.chevron_right, size: 20),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (!p.announcement) ...[
            const Divider(height: 1, color: Journal.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => liked = !liked),
                    icon: Icon(
                      liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 17,
                    ),
                    label: Text(
                      '${liked ? 'Liked' : 'Like'} · ${p.likes + (liked ? 1 : 0)}',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => thread = !thread),
                    icon: const Icon(Icons.chat_bubble_outline, size: 17),
                    label: Text('Comments · ${p.comments}'),
                  ),
                ],
              ),
            ),
            if (thread)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Areeba Khan',
                      style: Journal.type(13, weight: FontWeight.w700),
                    ),
                    Text(
                      p.album
                          ? 'I’ll bring my sketchbook too. See you at the library!'
                          : 'I’d love feedback on my final-year project.',
                      style: Journal.type(14),
                    ),
                    TextButton(
                      onPressed: () => widget.open('Comment'),
                      child: const Text('Write a comment'),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class ComposerEntry extends StatelessWidget {
  const ComposerEntry({super.key, required this.alumni, required this.open});
  final bool alumni;
  final OpenItem open;
  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 3),
    child: Column(
      children: [
        Row(
          children: [
            Initials(
              alumni ? 'HA' : 'MK',
              size: 36,
              color: const Color(0xffe8d5c0),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Material(
                color: Journal.paper,
                borderRadius: BorderRadius.circular(7),
                child: InkWell(
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => open('Create a post'),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Share with your community…',
                      style: Journal.type(14, color: Journal.muted),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                ),
                onPressed: () => open('Create a post'),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Write post'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                ),
                onPressed: () => open('Add images'),
                icon: const Icon(Icons.image_outlined, size: 17),
                label: const Text('Photo'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                ),
                onPressed: () => open('Project brief'),
                icon: const Icon(Icons.work_outline, size: 17),
                label: const Text('Project'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SupportColumn extends StatelessWidget {
  const SupportColumn({super.key, required this.alumni, required this.open});
  final bool alumni;
  final OpenItem open;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        color: const Color(0xffedf1e9),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Coming up', style: Journal.serif(24))),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: Color(0xffc7d1c5)),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Journal.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Journal.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 10,
                    ),
                    child: Column(
                      children: [
                        const SmallTitle('Dec'),
                        Text('14', style: Journal.serif(27)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alumni open hour',
                        style: Journal.type(15, weight: FontWeight.w700),
                      ),
                      Text(
                        'Monday · 3:00 pm\nSeminar room 2',
                        style: Journal.type(13, color: Journal.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => open('Announcements'),
              child: const Text('View announcements →'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('On your radar', style: Journal.serif(24)),
            const SizedBox(height: 6),
            _Opportunity(
              Icons.work_outline,
              'Project opening',
              'Campus map team',
              'Flutter developer',
              () => open('Projects'),
            ),
            const Divider(height: 1, color: Journal.line),
            _Opportunity(
              Icons.menu_book_outlined,
              'Academic resource',
              'Research methods guide',
              'Library collection',
              () => open('Resources'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.forum_outlined, size: 19),
                const SizedBox(width: 8),
                Expanded(child: Text('Mentorship', style: Journal.serif(23))),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              alumni
                  ? 'Two students requested portfolio feedback.'
                  : 'Your portfolio review request is awaiting a reply.',
              style: Journal.type(14),
            ),
            TextButton(
              onPressed: () => open('Mentorship'),
              child: Text(alumni ? 'Review requests →' : 'View my request →'),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Opportunity extends StatelessWidget {
  const _Opportunity(this.icon, this.kind, this.title, this.subtitle, this.tap);
  final IconData icon;
  final String kind, title, subtitle;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 31,
            height: 33,
            decoration: BoxDecoration(
              color: Journal.paper,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(icon, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kind, style: Journal.type(12, color: Journal.muted)),
                Text(title, style: Journal.type(15, weight: FontWeight.w600)),
                Text(subtitle, style: Journal.type(13, color: Journal.muted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 16, color: Journal.muted),
        ],
      ),
    ),
  );
}
