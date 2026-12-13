import 'package:flutter/material.dart';

import 'ui_components.dart';
import '../design/journal_tokens.dart';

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

String documentSize(num bytes) {
  if(bytes>0 && bytes<1000) return '<1 KB';
  final divisor = bytes >= 1000000 ? 1000000 : 1000;
  final value = bytes / divisor;
  return '${value.toStringAsFixed(value >= 10 || value == value.roundToDouble() ? 0 : 1)} ${divisor == 1000 ? 'KB' : 'MB'}';
}

class ResourceLibraryCard extends StatelessWidget {
  const ResourceLibraryCard({
    super.key,
    required this.data,
    required this.onOpen,
  });
  final Map<String, dynamic> data;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme,
        date = resourceDate(data['createdAt']);
    final format = data['format'], size = data['bytes'];
    final managed = data['fileAvailable'] == true;
    final icon = switch (format) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'xlsx' => Icons.table_chart_outlined,
      'pptx' => Icons.slideshow_outlined,
      _ => Icons.description_outlined,
    };
    final details = [
      data['type'],
      data['program'],
      if (data['semester'] != null) 'Semester ${data['semester']}',
      data['subject'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    final byline = [
      if (managed && format is String) format.toUpperCase(),
      if (managed && size is num) documentSize(size),
      if (!managed) 'File unavailable',
      data['authorName'],
      if (date != null)
        MaterialLocalizations.of(context).formatCompactDate(date),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    return Card(
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(JournalTokens.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: JournalTokens.tint,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(icon, color: JournalTokens.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] ?? 'Academic resource',
                      style: theme.titleLarge,
                    ),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(details, style: theme.bodyMedium),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        byline,
                        style: theme.bodySmall?.copyWith(
                          color: JournalTokens.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (data['saved'] == true)
                const Icon(
                  Icons.bookmark,
                  semanticLabel: 'Bookmarked',
                  size: 20,
                ),
              const Icon(
                Icons.chevron_right,
                semanticLabel: 'View resource details',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
                  if ((data['course'] ?? '').toString().isNotEmpty)
                    StatusPill(data['course']),
                  if (data['semester'] != null)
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
        if ((data['authorName'] ?? '').toString().isNotEmpty)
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
