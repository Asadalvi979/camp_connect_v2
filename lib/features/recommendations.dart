import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'community_discussion.dart';
import 'home_data_cache.dart';
import 'mentorship.dart';
import 'projects.dart';
import 'resources.dart';
import 'ui_components.dart';

Future<Map<String, dynamic>> fetchRecommendations(
  HomeDataCache cache, {
  bool force = false,
}) => cache.read(
  'recommendations',
  () async =>
      Map<String, dynamic>.from((await campusAction('getRecommendations', {}))),
  force: force,
);

class RecommendationsFeed extends StatefulWidget {
  const RecommendationsFeed({super.key, required this.cache});
  final HomeDataCache cache;
  @override
  State<RecommendationsFeed> createState() => _RecommendationsFeedState();
}

class _RecommendationsFeedState extends State<RecommendationsFeed> {
  Map<String, dynamic>? data;
  String? error;
  bool busy = false, expanded = false;
  @override
  void initState() {
    super.initState();
    data = widget.cache.peek('recommendations');
    load(force: false);
  }

  Future<void> load({bool force = true}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await fetchRecommendations(widget.cache, force: force);
      if (mounted) setState(() => data = Map<String, dynamic>.from(result));
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Recommendations could not load. Please check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> feedback(Map<String, dynamic> item, String action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await campusAction('setRecommendationFeedback', {
        'kind': item['kind'],
        'id': item['id'],
        'action': action,
      });
      if (mounted) {
        setState(() => busy = false);
        await load();
        if (mounted && action == 'hide') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Recommendation hidden.'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => feedback(item, 'undo'),
              ),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not save your preference. Please try again.';
        });
      }
    }
  }

  Future<void> manage() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _InterestEditor(data: data!),
    );
    if (changed == true && mounted) await load();
  }

  Future<void> open(Map<String, dynamic> item) async {
    final Widget page = switch (item['kind']) {
      'resource' => ResourceDetailPage(id: item['id']),
      'project' => ProjectDetail(id: item['id']),
      'community' => CommunityDiscussion(
        communityId: item['id'],
        name: item['title'],
      ),
      'mentor' => MentorProfilePage(
        mentor: Map<String, dynamic>.from(item['mentor']),
        canRequest: true,
      ),
      _ => throw StateError('Unsupported recommendation'),
    };
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    if (item['kind'] == 'community') widget.cache.invalidate('overview');
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final items = (data?['items'] as List? ?? [])
        .whereType<Map>()
        .map((v) => Map<String, dynamic>.from(v))
        .where(
          (v) =>
              v['id'] is String &&
              (v['id'] as String).trim().isNotEmpty &&
              v['title'] is String &&
              switch (v['kind']) {
                'resource' || 'project' || 'community' => true,
                'mentor' => v['mentor'] is Map && v['mentor']['id'] == v['id'],
                _ => false,
              },
        )
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'For you',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: busy || data == null ? null : manage,
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Manage interests'),
              ),
            ],
          ),
          const Text(
            'Based on your profile and chosen interests. No browsing-time tracking.',
            style: TextStyle(color: campusMuted, height: 1.5),
          ),
          const SizedBox(height: 12),
          if (busy && data == null)
            const CampusLoading(label: 'Finding suggestions for you…')
          else if (busy)
            const LinearProgressIndicator(minHeight: 2),
          if (error != null)
            CampusNotice(
              error!,
              tone: NoticeTone.error,
              action: TextButton(
                onPressed: busy ? null : load,
                child: const Text('Retry'),
              ),
            ),
          if (data != null && (data!['interests'] as List).isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CampusNotice(
                'Make this space more useful. Choose interests whenever you’re ready; it is optional.',
                action: TextButton(
                  onPressed: busy ? null : manage,
                  child: const Text('Choose interests'),
                ),
              ),
            ),
          if ((data?['unavailable'] as List? ?? []).isNotEmpty)
            const CampusNotice(
              'Some recommendation sources are unavailable. Other suggestions are still shown.',
              tone: NoticeTone.warning,
            ),
          if (data != null && items.isEmpty && !busy)
            const CampusNotice(
              'You’re caught up with the available suggestions. Explore a directory, update interests or reset feed feedback to discover more.',
            ),
          for (final item in items.take(expanded ? 8 : 4))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            {
                              'resource': 'RESOURCE',
                              'project': 'PROJECT',
                              'community': 'COMMUNITY',
                              'mentor': 'MENTOR',
                            }[item['kind']]!,
                            style: const TextStyle(
                              color: campusPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Recommendation options',
                          enabled: !busy,
                          onSelected: (v) => feedback(item, v),
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'hide',
                              child: Text('Not interested'),
                            ),
                            PopupMenuItem(
                              value: 'less',
                              child: Text(
                                'Show fewer ${item['kind']} suggestions',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Text(
                      item['title'],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['subtitle'] ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: campusMuted, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: campusPrimary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item['reason'] ?? '',
                            style: const TextStyle(
                              color: campusPrimary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => open(item),
                      icon: const Icon(Icons.arrow_forward, size: 17),
                      label: const Text('Explore suggestion'),
                    ),
                  ],
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (items.length > 4)
                TextButton(
                  onPressed: () => setState(() => expanded = !expanded),
                  child: Text(
                    expanded ? 'Show fewer cards' : 'More suggestions',
                  ),
                ),
              TextButton.icon(
                onPressed: busy ? null : load,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh suggestions'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InterestEditor extends StatefulWidget {
  const _InterestEditor({required this.data});
  final Map<String, dynamic> data;
  @override
  State<_InterestEditor> createState() => _InterestEditorState();
}

class _InterestEditorState extends State<_InterestEditor> {
  late final selected = List<String>.from(widget.data['interests']);
  final custom = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    custom.dispose();
    super.dispose();
  }

  void toggle(String value) {
    setState(() {
      error = null;
      if (selected.contains(value)) {
        selected.remove(value);
      } else if (selected.length < 12) {
        selected.add(value);
      } else {
        error = 'Choose up to 12 interests.';
      }
    });
  }

  Future<void> save({bool reset = false}) async {
    if (custom.text.trim().isNotEmpty && !reset) {
      setState(
        () =>
            error = 'Add your typed interest or clear the field before saving.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (reset) {
        await campusAction('setRecommendationFeedback', {'action': 'reset'});
      } else {
        await campusAction('saveRecommendationInterests', {
          'interests': selected,
        });
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is CampusException
              ? e.message
              : 'Could not save. Please retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      constraints: const BoxConstraints(maxWidth: 620),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your interests',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            const Text(
              'Choose up to 12 topics. You can remove all interests and keep browsing with profile-based suggestions.',
              style: TextStyle(color: campusMuted, height: 1.5),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in {
                  ...selected,
                  'Flutter',
                  'AI',
                  'Web development',
                  'Career guidance',
                  'Research',
                  'Design',
                  'Programming',
                  'Data science',
                })
                  FilterChip(
                    label: Text(v),
                    selected: selected.contains(v),
                    onSelected: busy ? null : (_) => toggle(v),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: custom,
              enabled: !busy,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Add another interest',
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        final value = custom.text.trim();
                        if (value.isEmpty) return;
                        if (selected.any(
                          (s) => s.toLowerCase() == value.toLowerCase(),
                        )) {
                          custom.clear();
                          return;
                        }
                        if (selected.length >= 12) {
                          setState(() => error = 'Choose up to 12 interests.');
                          return;
                        }
                        toggle(value);
                        custom.clear();
                      },
                icon: const Icon(Icons.add),
                label: const Text('Add interest'),
              ),
            ),
            const Divider(height: 28),
            Text(
              '${widget.data['hiddenCount'] ?? 0} hidden items · ${(widget.data['less'] as List? ?? []).length} content types shown less',
              style: const TextStyle(color: campusMuted),
            ),
            TextButton(
              onPressed: busy ? null : () => save(reset: true),
              child: const Text('Reset feed feedback'),
            ),
            const Text(
              'Reset restores hidden items and normal content-type priority. Saved interests remain unchanged.',
              style: TextStyle(color: campusMuted, fontSize: 12),
            ),
            if (error != null) CampusNotice(error!, tone: NoticeTone.error),
            if (busy) const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: const Text('Save interests'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
