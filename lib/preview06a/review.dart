import 'package:flutter/material.dart';

import 'system.dart';
import 'feed.dart' show samplePosts;

enum DraftVisual {
  unsaved(
    'Unsaved changes',
    'Keep editing or save your draft.',
    Icons.edit_outlined,
    Journal.muted,
  ),
  saving(
    'Saving draft…',
    'Writing to this device.',
    Icons.more_horiz,
    Journal.info,
  ),
  saved(
    'Saved on this device',
    'Your draft was saved at 10:42 am.',
    Icons.check_circle_outline,
    Journal.success,
  ),
  failed(
    'Couldn’t save draft',
    'Keep this form open. Free space and retry.',
    Icons.error_outline,
    Journal.error,
  ),
  waiting(
    'Waiting for connection',
    'You can edit this existing draft.',
    Icons.wifi_off,
    Journal.warning,
  ),
  submitting(
    'Submitting…',
    'Waiting for CampConnect to confirm.',
    Icons.cloud_upload_outlined,
    Journal.info,
  ),
  checking(
    'Checking publication',
    'The earlier request may have succeeded.',
    Icons.sync,
    Journal.info,
  ),
  retry(
    'Publication unconfirmed',
    'Check publication before trying again.',
    Icons.refresh,
    Journal.warning,
  ),
  blocked(
    'Publication blocked',
    'Your account or community access changed.',
    Icons.lock_outline,
    Journal.error,
  ),
  confirmed(
    'Published',
    'CampConnect confirmed this post.',
    Icons.verified_outlined,
    Journal.success,
  ),
  missing(
    'Image missing',
    'Reselect the image or remove it before sending.',
    Icons.broken_image_outlined,
    Journal.warning,
  ),
  unavailable(
    'Device storage unavailable',
    'Your changes cannot be saved on this device.',
    Icons.storage_outlined,
    Journal.error,
  );

  const DraftVisual(this.label, this.help, this.icon, this.color);
  final String label, help;
  final IconData icon;
  final Color color;
}

class StatusSample extends StatelessWidget {
  const StatusSample(this.state, {super.key});
  final DraftVisual state;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: state.color.withValues(alpha: .065),
        border: Border(left: BorderSide(color: state.color, width: 3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(state.icon, size: 20, color: state.color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.label,
                    style: Journal.type(
                      14,
                      color: state.color,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(state.help, style: Journal.type(13)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class PreviewDetail extends StatefulWidget {
  const PreviewDetail({super.key, required this.title, required this.alumni});
  final String title;
  final bool alumni;
  @override
  State<PreviewDetail> createState() => _PreviewDetailState();
}

class _PreviewDetailState extends State<PreviewDetail> {
  String text = '', group = 'Photography Society';
  bool preview = false, attempted = false;
  final edit = TextEditingController();
  final projectFields = <String, String>{};
  final photos = <String>[];
  static const requiredProject = [
    'Description',
    'Expected outcome',
    'Skills',
    'Team roles',
  ];
  String category = 'Campus services',
      difficulty = 'Intermediate',
      capacity = '3';
  String postCategory = 'Unspecified';
  bool get hasContent => text.trim().isNotEmpty || photos.isNotEmpty;
  bool get projectReady =>
      text.trim().isNotEmpty &&
      requiredProject.every((k) => (projectFields[k] ?? '').trim().isNotEmpty);
  Widget choice(
    String label,
    String current,
    List<String> options,
    ValueChanged<String> change,
  ) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in options) DropdownMenuItem(value: v, child: Text(v)),
      ],
      onChanged: (v) {
        if (v != null) setState(() => change(v));
      },
    ),
  );
  Widget projectField(String label) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      key: ValueKey(label),
      initialValue: projectFields[label],
      maxLines: label == 'Description' ? 3 : 1,
      decoration: InputDecoration(
        labelText:
            '$label${requiredProject.contains(label) ? " (required)" : " (optional)"}',
        errorText:
            attempted &&
                requiredProject.contains(label) &&
                (projectFields[label] ?? '').trim().isEmpty
            ? 'Enter ${label.toLowerCase()}.'
            : null,
      ),
      onChanged: (v) => setState(() => projectFields[label] = v),
    ),
  );
  @override
  void initState() {
    super.initState();
    if (widget.title == 'Add images') {
      photos.addAll(['Walk invitation', 'Workshop discussion']);
    }
  }

  @override
  void dispose() {
    edit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.title == 'Project brief',
        search = widget.title == 'Search campus',
        comment = widget.title == 'Comment';
    final sites = [
      'General Campus',
      'Photography Society',
      'Computing Circle',
      'Research methods guide',
      'Campus map team',
      ...samplePosts.map((p) => p.name),
    ];
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: Text(
        preview ? 'Review sample' : widget.title,
        style: Journal.serif(27),
      ),
      content: SizedBox(
        width: 450,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (search) ...[
              TextField(
                controller: edit,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Search sample content',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => text = v),
              ),
              const SizedBox(height: 8),
              for (final s in sites.where(
                (s) => s.toLowerCase().contains(text.toLowerCase()),
              ))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(s),
                ),
              if (!sites.any(
                (s) => s.toLowerCase().contains(text.toLowerCase()),
              ))
                const Text('No matching sample content.'),
            ] else if (preview) ...[
              const SmallTitle('Local design sample'),
              const SizedBox(height: 8),
              Text(
                project ? 'Project brief' : group,
                style: Journal.type(15, weight: FontWeight.w700),
              ),
              Text(text),
              if (!project && !comment && postCategory != 'Unspecified')
                Text(postCategory),
              if (project) ...[
                Text(
                  '$category · $difficulty · $capacity places including creator',
                ),
                for (final entry in projectFields.entries.where(
                  (e) => e.value.trim().isNotEmpty,
                ))
                  Text('${entry.key}: ${entry.value}'),
              ],
              for (final entry in photos.indexed)
                Text('Image ${entry.$1 + 1} · ${entry.$2}'),
            ] else ...[
              Text(
                'Design sample · edits last until this form closes.',
                style: Journal.type(13, color: Journal.muted),
              ),
              const SizedBox(height: 14),
              if (!project && !comment) ...[
                DropdownButtonFormField<String>(
                  initialValue: group,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Community (required)',
                  ),
                  items: [
                    for (final g in sites.take(3))
                      DropdownMenuItem(value: g, child: Text(g)),
                  ],
                  onChanged: (g) => setState(() => group = g!),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: edit,
                minLines: project ? 2 : 3,
                maxLines: 5,
                maxLength: project
                    ? 120
                    : comment
                    ? 1500
                    : 3000,
                decoration: InputDecoration(
                  labelText: project
                      ? 'Project title (required)'
                      : comment
                      ? 'Comment (required)'
                      : 'Post text',
                  errorText: attempted && !hasContent
                      ? 'Enter text to preview this sample.'
                      : null,
                ),
                onChanged: (v) => setState(() => text = v),
              ),
              if (project) ...[
                choice('Category (required)', category, [
                  'Campus services',
                  'Academic',
                  'Research',
                ], (v) => category = v),
                for (final label in requiredProject) projectField(label),
                choice('Difficulty (required)', difficulty, [
                  'Beginner',
                  'Intermediate',
                  'Advanced',
                ], (v) => difficulty = v),
                choice('Team size including you (required)', capacity, [
                  '2',
                  '3',
                  '4',
                  '5',
                  '6',
                ], (v) => capacity = v),
                for (final label in ['Deadline', 'Duration', 'Supporting URLs'])
                  projectField(label),
              ] else if (!comment) ...[
                const SizedBox(height: 8),
                choice('Category (optional)', postCategory, [
                  'Unspecified',
                  'Discussion',
                  'Campus event',
                ], (v) => postCategory = v),
                const SizedBox(height: 12),
                const SmallTitle('Ordered images'),
                for (final (index, photo) in photos.indexed)
                  Row(
                    children: [
                      Expanded(child: Text('${index + 1}. $photo')),
                      if (index > 0)
                        IconButton(
                          tooltip: 'Move $photo earlier',
                          onPressed: () => setState(() {
                            photos.removeAt(index);
                            photos.insert(index - 1, photo);
                          }),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                      IconButton(
                        tooltip: 'Remove $photo',
                        onPressed: () => setState(() => photos.removeAt(index)),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                TextButton.icon(
                  onPressed: photos.length < 2
                      ? () => setState(
                          () => photos.add(
                            [
                              'Walk invitation',
                              'Workshop discussion',
                            ].firstWhere((item) => !photos.contains(item)),
                          ),
                        )
                      : null,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add sample image'),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (!search)
          FilledButton(
            onPressed: () => setState(() {
              attempted = true;
              if (preview || (project ? projectReady : hasContent)) {
                preview = !preview;
              }
            }),
            child: Text(preview ? 'Edit sample' : 'Preview'),
          ),
      ],
    );
  }
}

class Direction {
  const Direction(
    this.name,
    this.font,
    this.primary,
    this.accent,
    this.bg,
    this.text,
    this.description,
    this.round,
  );
  final String name, font, description;
  final Color primary, accent, bg, text;
  final double round;
}

const directions = [
  Direction(
    'Academic Journal',
    'Liberation Serif',
    Journal.navy,
    Color(0xffa66d2a),
    Journal.paper,
    Journal.ink,
    'Serif headings, warm paper and an ink-blue sidebar.',
    7,
  ),
  Direction(
    'Campus Commons',
    'Inter',
    Color(0xff20584c),
    Color(0xffa94c3a),
    Color(0xfff2f7f3),
    Color(0xff20382f),
    'A light green canvas with more space between conversations.',
    14,
  ),
  Direction(
    'Network Desk',
    'Inter',
    Color(0xff283c61),
    Color(0xff346592),
    Color(0xfff1f4f8),
    Color(0xff202d40),
    'Cool slate, compact rows and fine dividers.',
    3,
  ),
];

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.boards, this.states = false});
  final bool boards, states;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  DraftVisual state = DraftVisual.saved;
  Future<void> detail(String s) => showDialog<void>(
    context: context,
    builder: (_) => PreviewDetail(title: s, alumni: false),
  );
  Widget board(Direction d) => Container(
    decoration: BoxDecoration(
      color: d.bg,
      border: Border.all(color: Journal.line),
      borderRadius: BorderRadius.circular(d.round),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          d.name,
          style: TextStyle(
            fontFamily: d.font,
            fontWeight: d == directions.first
                ? FontWeight.w400
                : FontWeight.w600,
            fontSize: 28,
            color: d.text,
          ),
        ),
        const SizedBox(height: 8),
        Text(d.description, style: Journal.type(14, color: d.text)),
        const SizedBox(height: 18),
        Row(
          children: [
            for (final c in [d.primary, d.accent, d.text, d.bg])
              Expanded(
                child: Container(
                  height: 20,
                  decoration: BoxDecoration(
                    color: c,
                    border: Border.all(color: Journal.line),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: EdgeInsets.all(d == directions.last ? 12 : 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Journal.line),
            borderRadius: BorderRadius.circular(d.round),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Photography Society',
                style: Journal.type(
                  13,
                  color: d.primary,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Campus photo walk',
                style: TextStyle(
                  fontFamily: d.font,
                  fontSize: 24,
                  color: d.text,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Saturday · Library steps',
                style: Journal.type(13, color: d.text),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => detail('Create a post'),
                style: FilledButton.styleFrom(
                  backgroundColor: d.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(d.round),
                  ),
                ),
                child: const Text('Write a post'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('CampConnect design review'),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
          child: const Text('Home preview'),
        ),
      ],
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SmallTitle('Phase 06A · Candidate'),
                const SizedBox(height: 6),
                Text(
                  widget.boards
                      ? 'Three visual directions'
                      : widget.states
                      ? 'Offline and publication states'
                      : 'Component showcase',
                  style: Journal.serif(38),
                ),
                const SizedBox(height: 20),
                if (widget.states)
                  LayoutBuilder(
                    builder: (context, c) {
                      final count = c.maxWidth > 840
                          ? 3
                          : c.maxWidth > 560
                          ? 2
                          : 1;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final state in DraftVisual.values)
                            SizedBox(
                              width: (c.maxWidth - (count - 1) * 12) / count,
                              child: StatusSample(state),
                            ),
                        ],
                      );
                    },
                  )
                else if (widget.boards)
                  LayoutBuilder(
                    builder: (context, c) => c.maxWidth >= 900
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final d in directions)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: board(d),
                                  ),
                                ),
                            ],
                          )
                        : Column(
                            children: [
                              for (final d in directions)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: board(d),
                                ),
                            ],
                          ),
                  )
                else ...[
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Actions and forms', style: Journal.serif(25)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              onPressed: () => detail('Create a post'),
                              child: const Text('Create a post'),
                            ),
                            OutlinedButton(
                              onPressed: () => detail('Project brief'),
                              child: const Text('Project brief'),
                            ),
                            TextButton(
                              onPressed: () => detail('Search campus'),
                              child: const Text('Search'),
                            ),
                            const FilledButton(
                              onPressed: null,
                              child: Text('Submitting…'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const TextField(
                          decoration: InputDecoration(
                            labelText: 'Project title (required)',
                            helperText:
                                'Name the project you want teammates to join.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Draft and publication feedback',
                          style: Journal.serif(25),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<DraftVisual>(
                          initialValue: state,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Sample state',
                          ),
                          items: [
                            for (final s in DraftVisual.values)
                              DropdownMenuItem(value: s, child: Text(s.label)),
                          ],
                          onChanged: (v) => setState(() => state = v!),
                        ),
                        const SizedBox(height: 12),
                        StatusSample(state),
                        TextButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/states'),
                          child: const Text('Compare all recovery states'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Managed file progress', style: Journal.serif(24)),
                        const SizedBox(height: 9),
                        const Text('Example upload · 40%'),
                        const SizedBox(height: 10),
                        const LinearProgressIndicator(
                          value: .4,
                          semanticsLabel: 'Example upload',
                          semanticsValue: '40%',
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Download pending · File unavailable on this device.',
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
