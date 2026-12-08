import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import 'community_discussion.dart';
import 'community_editor.dart';
import 'ui_components.dart';

class CommunityDirectory extends StatefulWidget {
  const CommunityDirectory({
    super.key,
    required this.uid,
    required this.onChanged,
  });
  final String uid;
  final VoidCallback onChanged;

  @override
  State<CommunityDirectory> createState() => _CommunityDirectoryState();
}

enum _DirectoryTab { mine, discover }

class _CommunityDirectoryState extends State<CommunityDirectory> {
  final search = TextEditingController();
  _DirectoryTab? selection;
  int visible = 12;
  String? pending;
  late var groups = activeGroups();
  late var memberships = memberGroups();

  Stream<CampusRows> activeGroups() => campusStore
      .collection('communities')
      .where('status', isEqualTo: 'Active')
      .snapshots();
  Stream<CampusRows> memberGroups() =>
      campusStore.collection('accounts/${widget.uid}/memberships').snapshots();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void select(_DirectoryTab tab) => setState(() {
    selection = tab;
    visible = 12;
    search.clear();
  });

  Future<void> changeMembership(
    CampusRow group,
    bool join,
    _DirectoryTab tab,
  ) async {
    if (pending != null) return;
    setState(() {
      selection = tab;
      pending = group.id;
    });
    try {
      await campusAction('setCommunityMembership', {
        'communityId': group.id,
        'join': join,
      });
      if (!mounted) return;
      setState(() => memberships = memberGroups());
      widget.onChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${join ? 'Joined' : 'Left'} ${group['name']}.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is CampusException
                  ? e.message
                  : 'Could not update membership. Try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => pending = null);
    }
  }

  Future<void> open(CampusRow group) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CommunityDiscussion(communityId: group.id, name: group['name']),
      ),
    );
    if (mounted) {
      setState(() => memberships = memberGroups());
      widget.onChanged();
    }
  }

  Widget groupCard(
    CampusRow group,
    bool joined,
    _DirectoryTab tab,
    bool updating,
  ) {
    final data = group.data();
    final metadata = [
      data['category'],
      data['department'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    return Card(
      key: ValueKey(group.id),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CommunityIdentity(data: data),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data['name'],
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (joined)
                  PopupMenuButton<String>(
                    tooltip: 'Membership options for ${data['name']}',
                    enabled: !updating,
                    onSelected: (_) => changeMembership(group, false, tab),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'leave', child: Text('Leave group')),
                    ],
                  ),
              ],
            ),
            if (metadata.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  metadata,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if ((data['description'] as String? ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  data['description'],
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (joined) ...[
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: CampusColors.tint,
                      foregroundColor: campusPrimary,
                    ),
                    onPressed: () => open(group),
                    icon: const Icon(Icons.forum_outlined, size: 18),
                    label: const Text('Open discussion'),
                  ),
                  const StatusPill('Joined'),
                ] else ...[
                  FilledButton.icon(
                    onPressed: updating
                        ? null
                        : () => changeMembership(group, true, tab),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      pending == group.id ? 'Joining…' : 'Join group',
                    ),
                  ),
                  TextButton(
                    onPressed: () => open(group),
                    child: const Text('Preview'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<CampusRows>(
    stream: groups,
    builder: (context, catalog) => StreamBuilder<CampusRows>(
      stream: memberships,
      builder: (context, mine) {
        if (catalog.hasError || mine.hasError) {
          return CampusNotice(
            'Could not load the group directory.',
            tone: NoticeTone.warning,
            action: TextButton(
              onPressed: () => setState(() {
                groups = activeGroups();
                memberships = memberGroups();
              }),
              child: const Text('Retry'),
            ),
          );
        }
        if (!catalog.hasData || !mine.hasData) {
          return const CampusLoading(label: 'Loading groups…');
        }
        final ids = {for (final m in mine.data!.docs) m.id};
        final all = catalog.data!.docs;
        final joined = all.where((g) => ids.contains(g.id)).toList();
        final tab =
            selection ??
            (joined.isEmpty ? _DirectoryTab.discover : _DirectoryTab.mine);
        final query = search.text.trim().toLowerCase();
        final inTab = tab == _DirectoryTab.mine ? joined : all;
        final matches =
            inTab
                .where(
                  (g) => [g['name'], g['department'], g['category']]
                      .whereType<String>()
                      .any((s) => s.toLowerCase().contains(query)),
                )
                .toList()
              ..sort(
                (a, b) => a['name'].toString().toLowerCase().compareTo(
                  b['name'].toString().toLowerCase(),
                ),
              );
        final updating =
            pending != null || mine.connectionState == ConnectionState.waiting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final scope in _DirectoryTab.values)
                    ChoiceChip(
                      avatar: Icon(
                        scope == _DirectoryTab.mine
                            ? Icons.groups_outlined
                            : Icons.explore_outlined,
                        size: 18,
                      ),
                      label: Text(
                        scope == _DirectoryTab.mine ? 'My groups' : 'Discover',
                      ),
                      showCheckmark: false,
                      selected: tab == scope,
                      onSelected: (_) {
                        if (scope != tab) select(scope);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: search,
              onChanged: (_) => setState(() => visible = 12),
              decoration: InputDecoration(
                labelText: tab == _DirectoryTab.mine
                    ? 'Search my groups'
                    : 'Search all groups',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() {
                          search.clear();
                          visible = 12;
                        }),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            if (matches.isNotEmpty) ...[
              Semantics(
                header: true,
                child: Text(
                  query.isNotEmpty
                      ? '${matches.length} ${matches.length == 1 ? 'match' : 'matches'}'
                      : tab == _DirectoryTab.mine
                      ? 'Joined groups (${joined.length})'
                      : 'Campus groups (${all.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              CampusGrid(
                children: [
                  for (final g in matches.take(visible))
                    groupCard(g, ids.contains(g.id), tab, updating),
                ],
              ),
              if (matches.length > visible)
                TextButton(
                  onPressed: () => setState(() => visible += 12),
                  child: const Text('Show more groups'),
                ),
            ] else if (query.isNotEmpty) ...[
              const EmptyPanel(
                'No matching groups',
                'Try another name, department or category.',
                icon: Icons.search_off,
              ),
              TextButton(
                onPressed: () => setState(() {
                  search.clear();
                  visible = 12;
                }),
                child: const Text('Show all in this tab'),
              ),
            ] else if (tab == _DirectoryTab.mine) ...[
              const EmptyPanel(
                'Your groups will appear here',
                'Join a campus group to follow its discussions.',
                icon: Icons.groups_outlined,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: () => select(_DirectoryTab.discover),
                  child: const Text('Discover groups'),
                ),
              ),
            ] else
              const EmptyPanel(
                'No campus groups yet',
                'Check back when your campus opens a group.',
                icon: Icons.groups_outlined,
              ),
          ],
        );
      },
    ),
  );
}
