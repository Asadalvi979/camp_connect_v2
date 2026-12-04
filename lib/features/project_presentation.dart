import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui_components.dart';

const projectCategories = [
  'General',
  'Mobile App',
  'Web Development',
  'AI / Data Science',
  'Design',
  'Research',
  'Other',
];
const projectTypes = ['FYP', 'Semester', 'Personal'];
bool projectDeadlinePassed(Map<String, dynamic> data) =>
    (data['applicationDeadline'] as Timestamp?)?.toDate().isBefore(
      DateTime.now(),
    ) ??
    false;
IconData projectCategoryIcon(String? category) => switch (category) {
  'Mobile App' => Icons.phone_android,
  'Web Development' => Icons.language,
  'AI / Data Science' => Icons.psychology_outlined,
  'Design' => Icons.palette_outlined,
  'Research' => Icons.science_outlined,
  _ => Icons.work_outline,
};

class ProjectOverview extends StatelessWidget {
  const ProjectOverview({
    super.key,
    required this.data,
    this.compact = false,
    this.preview = false,
  });
  final Map<String, dynamic> data;
  final bool compact, preview;
  @override
  Widget build(BuildContext context) {
    final skills = (data['skills'] ?? '')
        .toString()
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toSet();
    final deadline = (data['applicationDeadline'] as Timestamp?)?.toDate();
    final count = (data['members'] as List?)?.length ?? 1;
    final slots = ((data['capacity'] as int? ?? 4) - count).clamp(0, 20);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: CampusColors.tint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    projectCategoryIcon(data['category']),
                    color: campusTeal,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${data['category'] ?? 'General'} · ${data['projectType'] ?? 'Personal'}',
                      style: const TextStyle(color: campusTeal),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                data['title'],
                style: compact
                    ? Theme.of(context).textTheme.titleLarge
                    : Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(data['status']),
                  StatusPill('$count/${data['capacity']} members'),
                  if (projectDeadlinePassed(data))
                    const StatusPill('Applications closed')
                  else if (data['status'] == 'Open')
                    StatusPill('$slots open slots'),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'By ${data['ownerName'] ?? 'You'}${data['ownerCategory'] == null ? '' : ' · ${data['ownerCategory']}'}',
                style: const TextStyle(color: campusMuted),
              ),
              if (deadline != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Apply by ${deadline.day}/${deadline.month}/${deadline.year} · ${TimeOfDay.fromDateTime(deadline).format(context)}',
                  style: const TextStyle(color: campusMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (!compact) ...[
          Text('Overview', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
        ],
        Text(
          data['description'],
          maxLines: compact ? 3 : null,
          overflow: compact ? TextOverflow.ellipsis : null,
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 18),
        if (!compact) ...[
          Text(
            'Required skills',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final skill in compact ? skills.take(5) : skills)
              StatusPill(skill),
          ],
        ),
        if (!compact) ...[
          const SizedBox(height: 20),
          Text('Open roles', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(data['roles'], style: const TextStyle(height: 1.6)),
          if ([
            'githubUrl',
            'figmaUrl',
            'demoUrl',
          ].any((k) => (data[k] ?? '').toString().isNotEmpty)) ...[
            const Divider(height: 36),
            Text(
              'Project links',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in {
                  'githubUrl': 'GitHub',
                  'figmaUrl': 'Figma',
                  'demoUrl': 'Live demo',
                }.entries)
                  if ((data[entry.key] ?? '').toString().isNotEmpty)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text(entry.value),
                      onPressed: preview
                          ? null
                          : () async {
                              try {
                                final uri = Uri.parse(data[entry.key]);
                                if (uri.scheme != 'https' ||
                                    !await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    )) {
                                  throw Exception();
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Unable to open this project link.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                    ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
