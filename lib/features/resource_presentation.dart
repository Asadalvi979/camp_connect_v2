import 'package:flutter/material.dart';

import 'campus_links.dart';
import 'ui_components.dart';

const resourceTypes = [
  'Notes',
  'Slides',
  'Past Papers',
  'Assignment Guide',
  'Books / References',
  'Other',
];
bool validDriveResource(String value) {
  final uri = campusHttpsLink(value);
  if (uri == null || uri.host != 'drive.google.com' || uri.hasPort) {
    return false;
  }
  final match = RegExp(r'^/file/d/([\w-]+)(?:/view|/preview)?/?$')
      .firstMatch(uri.path);
  final id =
      match?.group(1) ??
      (uri.path == '/open' ? uri.queryParameters['id'] : null);
  return id != null && RegExp(r'^[\w-]{10,200}$').hasMatch(id);
}

IconData resourceIcon(String type) => switch (type) {
  'Slides' => Icons.slideshow_outlined,
  'Past Papers' => Icons.quiz_outlined,
  'Books / References' => Icons.menu_book_outlined,
  'Assignment Guide' => Icons.assignment_outlined,
  _ => Icons.description_outlined,
};
DateTime? resourceDate(dynamic value) => value is DateTime
    ? value
    : value is num
    ? DateTime.fromMillisecondsSinceEpoch(value.toInt())
    : null;

class ResourceOverview extends StatelessWidget {
  const ResourceOverview({super.key, required this.data, this.compact = false});
  final Map<String, dynamic> data;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final type = (data['type'] ?? 'Other').toString(),
        date = resourceDate(data['createdAt']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: compact ? CampusColors.tint : campusPrimary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    resourceIcon(type),
                    color: compact ? campusPrimary : CampusColors.apricot,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      type,
                      style: TextStyle(
                        color: compact ? campusPrimary : CampusColors.apricot,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                data['title'] ?? '',
                style: compact
                    ? Theme.of(context).textTheme.titleLarge
                    : Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(data['course'] ?? ''),
                  StatusPill('Semester ${data['semester']}'),
                  if ((data['academicSession'] ?? '').toString().isNotEmpty)
                    StatusPill(data['academicSession']),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if ((data['subject'] ?? '').toString().isNotEmpty)
          Text(data['subject'], style: Theme.of(context).textTheme.titleMedium),
        if ((data['department'] ?? '').toString().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Text(
              data['department'],
              style: const TextStyle(color: campusMuted),
            ),
          ),
        Text(
          data['description'] ?? '',
          maxLines: compact ? 3 : null,
          overflow: compact ? TextOverflow.ellipsis : null,
          style: const TextStyle(height: 1.6),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in (data['tags'] as List? ?? []).take(
              compact ? 4 : 8,
            ))
              StatusPill(tag.toString()),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Shared by ${data['authorName'] ?? 'You'}${data['authorCategory'] == null ? '' : ' · ${data['authorCategory']}'}',
          style: const TextStyle(color: campusMuted),
        ),
        if (date != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Uploaded ${MaterialLocalizations.of(context).formatMediumDate(date)}, ${date.year}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
