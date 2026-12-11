import 'package:flutter/material.dart';

import '../preview06a/feed.dart' show SupportColumn;
import '../preview06a/home.dart'
    show primaryNav, secondaryNav, navItems, moduleContent;
import '../preview06a/system.dart';
import 'forms.dart';
import 'posts.dart';

class CampusSignature extends StatelessWidget {
  const CampusSignature({
    super.key,
    this.inverse = false,
    this.markOnly = false,
    this.reviewRole,
  });
  final bool inverse, markOnly;
  final String? reviewRole;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'CampConnect, Riphah International University, Sahiwal campus',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 40,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Image.asset(
            'assets/images/riphah-sahiwal.png',
            fit: BoxFit.contain,
          ),
        ),
        if (!markOnly) ...[
          const SizedBox(width: 7),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CampConnect',
                    maxLines: 1,
                    softWrap: false,
                    style: Journal.serif(
                      23,
                      color: inverse ? Colors.white : Journal.ink,
                    ),
                  ),
                  Text(
                    reviewRole == null
                        ? 'SAHIWAL CAMPUS'
                        : '$reviewRole preview',
                    style: Journal.type(
                      10,
                      color: inverse ? Colors.white70 : Journal.muted,
                      weight: FontWeight.w600,
                    ).copyWith(letterSpacing: 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class RefinedHome extends StatefulWidget {
  const RefinedHome({
    super.key,
    required this.alumni,
    required this.drafts,
    required this.onRole,
  });
  final bool alumni;
  final ReviewDrafts drafts;
  final ValueChanged<bool> onRole;
  @override
  State<RefinedHome> createState() => _RefinedHomeState();
}

class _RefinedHomeState extends State<RefinedHome> {
  String selected = 'Home', filter = 'All posts';
  final removed = <FeedItem>{};
  final interactions = <FeedItem, FeedInteraction>{};
  final scaffold = GlobalKey<ScaffoldState>();
  final scroll = ScrollController();
  String get name => widget.alumni ? 'Hassan Ali' : 'Maira Khan';
  String get role => widget.alumni ? 'Alumni' : 'Student';
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void select(String value) {
    if (scaffold.currentState?.isDrawerOpen == true) {
      Navigator.pop(context);
    }
    setState(() => selected = value);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> search() async {
    var query = '';
    final results = <String, String>{
      for (final label in navItems.keys) label: label,
      for (final label in [campusGroup, ...joinedGroups]) label: 'Communities',
      'Research methods guide': 'Resources',
      'Campus map team': 'Projects',
      'Portfolio review': 'Mentorship',
    };
    final destination = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (c, refresh) {
          final matches = results.entries.where(
            (e) => e.key.toLowerCase().contains(query.trim().toLowerCase()),
          );
          return AlertDialog(
            scrollable: true,
            title: const Text('Search campus'),
            content: SizedBox(
              width: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Search sample destinations',
                    ),
                    onChanged: (v) => refresh(() => query = v),
                  ),
                  if (matches.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('No matching destinations.'),
                    ),
                  for (final result in matches)
                    TextButton(
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => Navigator.pop(c, result.value),
                      child: Text(result.key),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
    if (mounted && destination != null) select(destination);
  }

  Widget navigation(bool rail) {
    Widget link(String label, IconData icon) {
      final active = selected == label;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Tooltip(
          message: rail ? label : '',
          excludeFromSemantics: true,
          child: Semantics(
            selected: active,
            button: true,
            label: rail ? label : null,
            child: Material(
              color: active ? Journal.selected : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              child: InkWell(
                focusColor: const Color(0xff816135),
                hoverColor: Colors.white12,
                onTap: () => select(label),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: rail ? 0 : 10),
                    child: Row(
                      mainAxisAlignment: rail
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        Icon(
                          icon,
                          color: active
                              ? Journal.goldLight
                              : const Color(0xffd5e0e1),
                          size: 21,
                        ),
                        if (!rail) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              label,
                              style: Journal.type(
                                14,
                                color: Colors.white,
                                weight: active
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (active)
                            const Icon(
                              Icons.circle,
                              size: 6,
                              color: Journal.goldLight,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: Journal.sidebar,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: 18,
                horizontal: rail ? 5 : 13,
              ),
              child: CampusSignature(inverse: true, markOnly: rail),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: rail ? 6 : 12),
                children: [
                  if (!rail)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 4, 0, 7),
                      child: SmallTitle('Workspace', inverse: true),
                    ),
                  for (final e in primaryNav.entries) link(e.key, e.value),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 9),
                    child: Divider(color: Colors.white24, height: 1),
                  ),
                  if (!rail)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 4, 0, 7),
                      child: SmallTitle('Campus', inverse: true),
                    ),
                  for (final e in secondaryNav.entries) link(e.key, e.value),
                  link('Settings', Icons.settings_outlined),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            Tooltip(
              message: 'Open $name profile',
              child: InkWell(
                onTap: () => select('Profile'),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 58),
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Initials(widget.alumni ? 'HA' : 'MK', size: 32),
                        if (!rail) ...[
                          const SizedBox(width: 9),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: Journal.type(14, color: Colors.white),
                                ),
                                Text(
                                  '$role · Design preview',
                                  style: Journal.type(
                                    11,
                                    color: Colors.white70,
                                  ),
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
          ],
        ),
      ),
    );
  }

  Widget reviewMenu() => PopupMenuButton<String>(
    tooltip: 'Design preview options',
    icon: const Icon(Icons.more_horiz),
    onSelected: (v) {
      if (v == 'Student' || v == 'Alumni') {
        widget.onRole(v == 'Alumni');
      } else {
        Navigator.pushNamed(
          context,
          v == 'Component showcase' ? '/components' : '/states',
        );
      }
    },
    itemBuilder: (_) => [
      PopupMenuItem(enabled: false, child: Text('$role · Design preview')),
      for (final v in [
        'Student',
        'Alumni',
        'Component showcase',
        'Recovery states',
      ])
        PopupMenuItem(value: v, child: Text(v)),
    ],
  );
  Widget top(bool compact) => Material(
    color: Journal.surface,
    child: SafeArea(
      bottom: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 52 : 56),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 20),
          child: Row(
            children: [
              if (compact) ...[
                IconButton(
                  tooltip: 'Campus destinations',
                  onPressed: () => scaffold.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu),
                ),
                Expanded(child: CampusSignature(reviewRole: role)),
              ] else
                Expanded(
                  child: Text(
                    'Riphah International University · Sahiwal · $role preview',
                    style: Journal.type(14, color: Journal.muted),
                  ),
                ),
              if (compact)
                IconButton(
                  tooltip: 'Search campus',
                  onPressed: search,
                  icon: const Icon(Icons.search),
                )
              else
                TextButton.icon(
                  onPressed: search,
                  icon: const Icon(Icons.search),
                  label: const Text('Search campus'),
                ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => select('Notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              reviewMenu(),
            ],
          ),
        ),
      ),
    ),
  );
  Widget bottom() => Material(
    color: Journal.surface,
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          for (final e in primaryNav.entries)
            Expanded(
              child: Tooltip(
                message: e.key,
                excludeFromSemantics: true,
                child: Semantics(
                  label: e.key,
                  selected: e.key == selected,
                  button: true,
                  excludeSemantics: true,
                  onTap: () => select(e.key),
                  child: InkWell(
                    onTap: () => select(e.key),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 54),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: e.key == selected
                                  ? const Color(0xffe3ebe6)
                                  : null,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Icon(e.value, size: 21, color: Journal.navy),
                          ),
                          if (MediaQuery.textScalerOf(context).scale(14) < 20)
                            Text(
                              e.key,
                              style: Journal.type(
                                11,
                                weight: e.key == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
  Widget pending() => TextButton.icon(
    onPressed: () => select('Mentorship'),
    icon: const Icon(Icons.forum_outlined, size: 17),
    label: Text(widget.alumni ? '2 requests' : 'My request'),
  );
  Widget composer() => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    child: Row(
      children: [
        Initials(widget.alumni ? 'HA' : 'MK', size: 32),
        const SizedBox(width: 8),
        Expanded(
          child: TextButton(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: () => openEditor(context, widget.drafts, project: false),
            child: Text(
              'Write a community post',
              style: Journal.type(14, weight: FontWeight.w600),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Add post images',
          onPressed: () =>
              openEditor(context, widget.drafts, project: false, attach: true),
          icon: const Icon(Icons.add_photo_alternate_outlined),
        ),
        IconButton(
          tooltip: 'Create a project',
          onPressed: () => openEditor(context, widget.drafts, project: true),
          icon: const Icon(Icons.work_outline),
        ),
      ],
    ),
  );
  Widget feed(bool compact, bool aside) {
    final filters = {
      'All posts': 'General Campus, joined communities and eligible notices',
      'My communities': 'Posts from your joined interest communities',
      'Notices': 'Announcements addressed to your audience',
    };
    final items = feedItems.where(
      (p) =>
          !removed.contains(p) &&
          (filter == 'All posts' ||
              (filter == 'My communities'
                  ? joinedGroups.contains(p.group) && !p.notice
                  : p.notice)),
    );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        composer(),
        Wrap(
          spacing: 12,
          children: [
            for (final entry in filters.entries)
              Tooltip(
                message: entry.value,
                excludeFromSemantics: true,
                child: Semantics(
                  selected: filter == entry.key,
                  button: true,
                  hint: entry.value,
                  child: InkWell(
                    onTap: () => setState(() => filter = entry.key),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 48,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: filter == entry.key
                                ? Journal.navy
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        entry.key,
                        style: Journal.type(
                          13,
                          color: filter == entry.key
                              ? Journal.navy
                              : Journal.muted,
                          weight: filter == entry.key
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (final p in items) ...[
          FeedCard(
            p,
            key: ValueKey(p),
            member: widget.alumni ? SampleMember.alumni : SampleMember.student,
            interaction: interactions.putIfAbsent(p, FeedInteraction.new),
            onDelete: () => setState(() => removed.add(p)),
          ),
          const SizedBox(height: 10),
        ],
        if (!aside) SupportColumn(alumni: widget.alumni, open: select),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) const SmallTitle('Friday, 11 December'),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Campus feed',
                style: Journal.serif(compact ? 30 : 39),
              ),
            ),
            pending(),
          ],
        ),
        const SizedBox(height: 6),
        if (aside)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: list),
              const SizedBox(width: 20),
              Expanded(
                flex: 3,
                child: SupportColumn(alumni: widget.alumni, open: select),
              ),
            ],
          )
        else
          list,
      ],
    );
  }

  Widget detail() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(selected, style: Journal.serif(32)),
      const SizedBox(height: 14),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (selected == 'Mentorship')
              Text(
                widget.alumni
                    ? '2 incoming portfolio review requests'
                    : 'Your outgoing portfolio review request',
                style: Journal.type(16, weight: FontWeight.w600),
              ),
            if (selected == 'Profile') Text('$name · $role'),
            if (selected == 'Settings')
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/components'),
                child: const Text('Open component showcase'),
              ),
            for (final v in moduleContent[selected] ?? <String>[])
              if (navItems.containsKey(v))
                Material(
                  color: Colors.transparent,
                  child: ListTile(title: Text(v), onTap: () => select(v)),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(v),
                ),
            if (selected == 'Projects')
              FilledButton(
                onPressed: () =>
                    openEditor(context, widget.drafts, project: true),
                child: const Text('Create a project'),
              ),
          ],
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => select('Home'),
          child: const Text('Back to feed'),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, box) {
      final compact = box.maxWidth < Journal.compact,
          largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
      final wide = box.maxWidth >= Journal.wide && !largeText,
          aside = box.maxWidth >= Journal.aside && !largeText;
      return Scaffold(
        key: scaffold,
        drawer: compact ? Drawer(child: navigation(false)) : null,
        bottomNavigationBar: compact ? bottom() : null,
        body: Row(
          children: [
            if (!compact)
              SizedBox(width: wide ? 218 : 72, child: navigation(!wide)),
            Expanded(
              child: Column(
                children: [
                  top(compact),
                  const Divider(height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scroll,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: aside
                                ? Journal.workspaceWidth
                                : Journal.readingWidth,
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              compact ? 12 : 26,
                              compact ? 3 : 19,
                              compact ? 12 : 26,
                              20,
                            ),
                            child: selected == 'Home'
                                ? feed(compact, aside)
                                : detail(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
