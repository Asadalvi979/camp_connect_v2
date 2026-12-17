import 'package:flutter/material.dart';

import '../design/journal_tokens.dart';
import 'campus_links.dart';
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
const projectDifficulties = ['Beginner', 'Intermediate', 'Advanced'];
bool projectDeadlinePassed(Map<String, dynamic> data) =>
    (data['applicationDeadline'] as DateTime?)?.isBefore(DateTime.now()) ??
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
    final links = <String, Uri>{
      for (final entry in const {
        'githubUrl': 'GitHub',
        'figmaUrl': 'Figma',
        'demoUrl': 'Live demo',
      }.entries)
        if (campusHttpsLink(data[entry.key]) case final Uri uri)
          entry.value: uri,
    };
    final deadline = (data['applicationDeadline'] as DateTime?);
    final count = data['memberCount'] as int?;
    final capacity = data['capacity'] as int?;
    final slots = count != null && capacity != null && capacity > 0
        ? (capacity - count).clamp(0, capacity)
        : null;
    if (compact) {
      final roles = (data['roles'] as String? ?? '')
          .split(',')
          .map((v) => v.trim())
          .where((v) => v.isNotEmpty);
      final theme = Theme.of(context).textTheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                data['category'] ?? '',
                style: theme.labelLarge?.copyWith(color: JournalTokens.accent),
              ),
              StatusPill(data['status']),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(data['title'], style: theme.headlineSmall),
          ),
          const SizedBox(height: 4),
          Text(
            'By ${data['ownerName'] ?? 'Campus member'}',
            style: theme.bodySmall,
          ),
          const SizedBox(height: 12),
          Text(
            data['description'],
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.bodyMedium,
          ),
          if (roles.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Roles · ${roles.join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.labelLarge,
              ),
            ),
          if (skills.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final skill in skills.take(3)) StatusPill(skill),
                ],
              ),
            ),
          const Divider(height: 24),
          if (slots != null)
            Text('$count/$capacity members', style: theme.labelLarge),
          Text(
            [
              if (data['difficulty'] is String) data['difficulty'],
              if (projectDeadlinePassed(data) || data['admissions'] == false)
                'Applications closed'
              else if (data['status'] == 'Open' && slots != null)
                slots == 1 ? '1 open slot' : '$slots open slots',
            ].join(' · '),
            style: theme.bodySmall,
          ),
          const SizedBox(height: 12),
        ],
      );
    }
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              projectCategoryIcon(data['category']),
              color: JournalTokens.accent,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                [
                  data['category'],
                  data['difficulty'],
                ].whereType<String>().join(' · '),
                style: theme.labelLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(data['title'], style: theme.headlineMedium),
        ),
        Text(
          'By ${data['ownerName'] ?? (preview ? 'You' : 'Campus member')}${data['ownerCategory'] == null ? '' : ' · ${data['ownerCategory']}'}',
          style: theme.bodyMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            StatusPill(data['status']),
            if (slots != null) StatusPill('$count/$capacity members'),
            if (projectDeadlinePassed(data) || data['admissions'] == false)
              const StatusPill('Applications closed')
            else if (data['status'] == 'Open' && slots != null)
              StatusPill(slots == 1 ? '1 open slot' : '$slots open slots'),
          ],
        ),
        if (deadline != null)
          Text(
            'Apply by ${MaterialLocalizations.of(context).formatMediumDate(deadline)} · ${TimeOfDay.fromDateTime(deadline).format(context)}',
          ),
        const Divider(height: 32),
        Text('Overview', style: theme.titleMedium),
        const SizedBox(height: 4),
        Text(data['description']),
        if (data['outcome'] case final String outcome
            when outcome.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Expected outcome', style: theme.titleMedium),
          Text(outcome),
        ],
        if (data['duration'] case final String duration
            when duration.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Expected duration · $duration'),
        ],
        const SizedBox(height: 16),
        Text('Required skills', style: theme.titleMedium),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final skill in skills) StatusPill(skill)],
        ),
        const SizedBox(height: 12),
        Text('Open roles', style: theme.titleMedium),
        Text(data['roles']),
        if (links.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Project links', style: theme.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (final link in links.entries)
                OutlinedButton.icon(
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(link.key),
                  onPressed: preview
                      ? null
                      : () => openCampusLink(
                          context,
                          link.value,
                          failureMessage: 'Unable to open this project link.',
                        ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class ProjectApplicantCard extends StatelessWidget {
  const ProjectApplicantCard({
    super.key,
    required this.application,
    required this.creator,
    required this.actions,
    required this.openLink,
    required this.date,
  });
  final Map<String, dynamic> application;
  final bool creator;
  final List<Widget> actions;
  final ValueChanged<Uri> openLink;
  final DateTime? date;
  @override
  Widget build(BuildContext context) {
    final a = application, theme = Theme.of(context).textTheme;
    final name =
        (creator ? a['name'] : a['title']) as String? ?? 'Campus member';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: JournalTokens.tint,
                  foregroundColor: JournalTokens.primary,
                  child: Text(
                    name.trim().isEmpty
                        ? '?'
                        : name.trim().characters.first.toUpperCase(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(name, style: theme.titleLarge),
                      ),
                      if (a['preferredRole'] case final String role)
                        Text(role, style: theme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusPill(a['state']),
                if (date != null)
                  Text(
                    'Submitted ${MaterialLocalizations.of(context).formatMediumDate(date!.toLocal())}',
                    style: theme.bodySmall,
                  ),
              ],
            ),
            if (a['skills'] case final List skills when skills.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Relevant skills', style: theme.labelLarge),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [for (final skill in skills) StatusPill(skill)],
              ),
            ],
            for (final (field, label) in [
              ('experience', 'Experience'),
              ('reason', 'Motivation'),
            ])
              if (a[field] case final String body when body.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(label, style: theme.labelLarge),
                Text(body),
              ],
            for (final link in a['portfolio'] ?? [])
              if (campusHttpsLink(link) case final Uri uri)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => openLink(uri),
                    icon: const Icon(Icons.open_in_new),
                    label: Text('Portfolio · ${uri.host}'),
                  ),
                ),
            if (actions.isNotEmpty) ...[
              const Divider(height: 24),
              Wrap(spacing: 8, runSpacing: 4, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

String projectFileSize(int bytes) {
  if (bytes < 1000) return '$bytes B';
  if (bytes < 1000000) return '${(bytes / 1000).toStringAsFixed(1)} kB';
  return '${(bytes / 1000000).toStringAsFixed(1)} MB';
}

class ProjectMessageCard extends StatelessWidget {
  const ProjectMessageCard({
    super.key,
    required this.message,
    required this.when,
    required this.onDownload,
  });
  final Map<String, dynamic> message;
  final DateTime? when;
  final VoidCallback onDownload;
  @override
  Widget build(BuildContext context) {
    final mine = message['own'] == true,
        theme = Theme.of(context).textTheme,
        m = message;
    final type = switch (m['fileType']) {
      'application/pdf' => 'PDF',
      'image/jpeg' => 'JPEG',
      'image/png' => 'PNG',
      _ => null,
    };
    final stamp = when?.toLocal();
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Card(
          color: mine ? JournalTokens.tint : JournalTokens.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      mine ? '${m['name']} · You' : m['name'],
                      style: theme.labelLarge,
                    ),
                    if (stamp != null)
                      Text(
                        '${MaterialLocalizations.of(context).formatShortDate(stamp)} · ${TimeOfDay.fromDateTime(stamp).format(context)}',
                        style: theme.bodySmall,
                      ),
                  ],
                ),
                if ((m['body'] ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: SelectableText(m['body']),
                  ),
                if (type != null)
                  OutlinedButton.icon(
                    onPressed: onDownload,
                    icon: const Icon(Icons.file_download_outlined),
                    label: Text(
                      'Download $type${m['fileSize'] is num ? ' · ${projectFileSize((m['fileSize'] as num).toInt())}' : ''}',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
