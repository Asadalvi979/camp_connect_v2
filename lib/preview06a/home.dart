import 'package:flutter/material.dart';

import 'feed.dart';
import 'review.dart';
import 'system.dart';

const primaryNav = <String, IconData>{
  'Home': Icons.home_outlined,
  'Communities': Icons.groups_outlined,
  'Explore': Icons.explore_outlined,
  'Messages': Icons.chat_bubble_outline,
  'Profile': Icons.person_outline,
};
const secondaryNav = <String, IconData>{
  'Resources': Icons.menu_book_outlined,
  'Projects': Icons.work_outline,
  'Mentorship': Icons.forum_outlined,
  'Announcements': Icons.campaign_outlined,
};
const navItems = {
  ...primaryNav,
  ...secondaryNav,
  'Settings': Icons.settings_outlined,
};
const moduleContent = <String, List<String>>{
  'Communities': ['General Campus', 'Photography Society', 'Computing Circle'],
  'Explore': ['Resources', 'Projects', 'Mentorship', 'Announcements'],
  'Projects': [
    'Campus map team',
    'A Flutter developer is wanted for an accessible campus map.',
  ],
  'Resources': [
    'Research methods guide',
    'Library collection · Academic writing',
  ],
  'Mentorship': ['Portfolio review', 'Alumni open hour · Monday, 14 December'],
  'Announcements': [
    'Alumni open hour · 14 December',
    'Extended library hours · Revision week',
  ],
  'Notifications': [
    'Photography Society added a walk invitation.',
    'The library posted an announcement.',
  ],
  'Messages': ['No conversations in this preview.'],
};

class HomePreview extends StatefulWidget {
  const HomePreview({super.key, this.initialAlumni = false});
  final bool initialAlumni;
  @override
  State<HomePreview> createState() => _HomePreviewState();
}

class _HomePreviewState extends State<HomePreview> {
  late bool alumni = widget.initialAlumni;
  String selected = 'Home', filter = 'All posts';
  final scaffold = GlobalKey<ScaffoldState>();
  final scroll = ScrollController();
  String get name => alumni ? 'Hassan Ali' : 'Maira Khan';
  String get role => alumni ? 'Alumni' : 'Student';
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void select(String label) {
    if (scaffold.currentState?.isDrawerOpen == true) Navigator.pop(context);
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => selected = label);
  }

  void open(String value) {
    if (navItems.containsKey(value) || value == 'Notifications') {
      select(value);
      return;
    }
    if (value == 'Design directions' || value == 'Component showcase') {
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ReviewPage(boards: value == 'Design directions'),
        ),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (c) => PreviewDetail(title: value, alumni: alumni),
    );
  }

  Widget navLink(String label, IconData icon, bool rail) {
    final chosen = label == selected;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Tooltip(
        message: rail ? label : '',
        child: Semantics(
          button: true,
          selected: chosen,
          label: rail ? label : null,
          child: Material(
            color: chosen ? Journal.selected : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              focusColor: const Color(0xff76582f),
              hoverColor: Colors.white12,
              borderRadius: BorderRadius.circular(6),
              onTap: () => select(label),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: rail ? 0 : 13,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: rail
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: chosen
                            ? Journal.goldLight
                            : const Color(0xffcfdbdd),
                      ),
                      if (!rail) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: Journal.type(
                              14,
                              color: Colors.white,
                              weight: chosen
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (chosen)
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

  Widget side(bool rail) {
    return Material(
      color: Journal.sidebar,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                rail ? 8 : 20,
                22,
                rail ? 8 : 10,
                23,
              ),
              child: Brand(inverse: true, markOnly: rail),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: rail ? 8 : 12),
                children: [
                  if (!rail)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 0, 6),
                      child: SmallTitle('Workspace', inverse: true),
                    ),
                  for (final e in primaryNav.entries)
                    navLink(e.key, e.value, rail),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: Color(0xff3e5963)),
                  ),
                  if (!rail)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 0, 4),
                      child: SmallTitle('Campus', inverse: true),
                    ),
                  for (final e in secondaryNav.entries)
                    navLink(e.key, e.value, rail),
                  navLink('Settings', Icons.settings_outlined, rail),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xff3e5963)),
            Padding(
              padding: EdgeInsets.all(rail ? 6 : 12),
              child: InkWell(
                onTap: () => select('Profile'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisAlignment: rail
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      Semantics(
                        label: 'Open $name profile, $role preview',
                        child: Initials(
                          alumni ? 'HA' : 'MK',
                          size: 34,
                          color: const Color(0xffe9d3b4),
                        ),
                      ),
                      if (!rail) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                style: Journal.type(
                                  14,
                                  color: Colors.white,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '$role preview',
                                style: Journal.type(
                                  12,
                                  color: const Color(0xffd2e0df),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ],
                    ],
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
    tooltip: 'Preview options',
    icon: const Icon(Icons.more_horiz),
    onSelected: (v) {
      if (v == 'Student' || v == 'Alumni') {
        setState(() {
          alumni = v == 'Alumni';
          selected = 'Home';
        });
        if (scroll.hasClients) scroll.jumpTo(0);
      } else {
        open(v);
      }
    },
    itemBuilder: (_) => [
      const PopupMenuItem(
        enabled: false,
        child: Text('Synthetic design preview'),
      ),
      for (final v in ['Student', 'Alumni'])
        CheckedPopupMenuItem(
          value: v,
          checked: role == v,
          child: Text('$v view'),
        ),
      const PopupMenuDivider(),
      for (final v in ['Design directions', 'Component showcase'])
        PopupMenuItem(value: v, child: Text(v)),
    ],
  );
  Widget top(bool mobile) {
    return Container(
      color: Journal.surface,
      padding: EdgeInsets.symmetric(horizontal: mobile ? 8 : 24),
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Row(
            children: [
              if (mobile) ...[
                IconButton(
                  tooltip: 'All destinations',
                  onPressed: () => scaffold.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu, size: 21),
                ),
                Expanded(
                  child: Brand(
                    showMark: false,
                    markOnly: MediaQuery.textScalerOf(context).scale(14) > 20,
                    subtitle: '$role preview',
                  ),
                ),
              ] else ...[
                const Icon(
                  Icons.account_balance_outlined,
                  size: 17,
                  color: Journal.muted,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Riphah International University · $role preview',
                    style: Journal.type(14, color: Journal.muted),
                  ),
                ),
              ],
              if (mobile)
                IconButton(
                  tooltip: 'Search campus',
                  onPressed: () => open('Search campus'),
                  icon: const Icon(Icons.search, size: 21),
                )
              else
                TextButton.icon(
                  onPressed: () => open('Search campus'),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Search campus'),
                ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => select('Notifications'),
                icon: const Icon(Icons.notifications_none_outlined, size: 22),
              ),
              reviewMenu(),
            ],
          ),
        ),
      ),
    );
  }

  Widget bottom() {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SafeArea(
      top: false,
      child: Material(
        color: Journal.surface,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in primaryNav.entries)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: selected == e.key,
                  child: InkWell(
                    onTap: () => select(e.key),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 28,
                            width: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected == e.key
                                  ? const Color(0xffe2ebe6)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(e.value, size: 22, color: Journal.navy),
                          ),
                          if (scale <= 1.35)
                            Text(
                              e.key,
                              style: Journal.type(
                                11,
                                color: Journal.navy,
                                weight: selected == e.key
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            )
                          else
                            Semantics(
                              label: e.key,
                              child: const SizedBox(height: 9),
                            ),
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

  Widget heading(String title, double size) =>
      Semantics(header: true, child: Text(title, style: Journal.serif(size)));
  Widget feed(bool mobile, bool aside) {
    final posts = samplePosts.where(
      (p) =>
          filter == 'All posts' ||
          (filter == 'My communities'
              ? p.group != 'General Campus'
              : p.announcement),
    );
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ComposerEntry(alumni: alumni, open: open),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          children: [
            for (final f in ['All posts', 'My communities', 'Notices'])
              Semantics(
                selected: filter == f,
                button: true,
                child: InkWell(
                  onTap: () => setState(() => filter = f),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 48,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: filter == f
                              ? Journal.navy
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      f,
                      style: Journal.type(
                        13,
                        color: filter == f ? Journal.navy : Journal.muted,
                        weight: filter == f ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final p in posts) ...[
          PostCard(p, key: ValueKey(p.name), open: open),
          const SizedBox(height: 12),
        ],
        if (!aside) SupportColumn(alumni: alumni, open: open),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SmallTitle('Friday, 11 December'),
                  const SizedBox(height: 5),
                  heading('Campus feed', mobile ? 34 : 42),
                ],
              ),
            ),
            if (!mobile)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'Latest first',
                  style: Journal.type(13, color: Journal.muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (aside)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: main),
              const SizedBox(width: 22),
              Expanded(
                flex: 3,
                child: SupportColumn(alumni: alumni, open: open),
              ),
            ],
          )
        else
          main,
      ],
    );
  }

  Widget destination() {
    final entries = moduleContent[selected] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SmallTitle('Design preview'),
        const SizedBox(height: 7),
        heading(selected, 36),
        const SizedBox(height: 18),
        if (selected == 'Profile')
          Panel(
            child: ListTile(
              leading: Initials(alumni ? 'HA' : 'MK'),
              title: Text(name),
              subtitle: Text(
                '$role · Riphah International University, Sahiwal',
              ),
            ),
          )
        else if (selected == 'Settings')
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Preview settings', style: Journal.serif(23)),
                const Text(
                  'Use the preview options menu to switch roles or compare the designs.',
                ),
                TextButton(
                  onPressed: () => open('Component showcase'),
                  child: const Text('Open component showcase'),
                ),
              ],
            ),
          )
        else
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in entries)
                  if (navItems.containsKey(item))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item),
                      trailing: const Icon(Icons.arrow_forward),
                      onTap: () => select(item),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(item, style: Journal.type(16)),
                    ),
                if (selected == 'Mentorship')
                  Text(
                    alumni ? '2 incoming requests' : '1 outgoing request',
                    style: Journal.type(14, color: Journal.muted),
                  ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: () => select('Home'),
          icon: const Icon(Icons.arrow_back, size: 17),
          label: const Text('Back to feed'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
      final mobile = c.maxWidth < Journal.compact,
          wide = c.maxWidth >= Journal.wide && !largeText,
          aside = c.maxWidth >= Journal.aside && !largeText;
      return Scaffold(
        key: scaffold,
        drawer: mobile ? Drawer(child: side(false)) : null,
        bottomNavigationBar: mobile ? bottom() : null,
        body: Row(
          children: [
            if (!mobile) SizedBox(width: wide ? 218 : 72, child: side(!wide)),
            Expanded(
              child: Column(
                children: [
                  top(mobile),
                  const Divider(height: 1, color: Journal.line),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scroll,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: aside
                                ? Journal.workspaceWidth
                                : Journal.readingWidth,
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              mobile ? 12 : 28,
                              mobile ? 17 : 26,
                              mobile ? 12 : 28,
                              24,
                            ),
                            child: selected == 'Home'
                                ? feed(mobile, aside)
                                : destination(),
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
