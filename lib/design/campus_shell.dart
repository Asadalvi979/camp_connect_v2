import 'package:flutter/material.dart';

import '../features/ui_components.dart';
import 'member_home_style.dart';

class CampusDestination {
  const CampusDestination(
    this.label,
    this.icon,
    this.onTap, {
    this.selected = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
}

/// Keeps the desktop navigation alongside, rather than above, the workspace.
class CampusShell extends StatelessWidget {
  const CampusShell({
    super.key,
    required this.title,
    required this.destinations,
    required this.child,
    required this.onLogout,
    this.onProfile,
    this.onHomeSection,
    this.onHomeRefresh,
    this.secondary = const [],
    this.actions = const [],
    this.name = 'Campus member',
    this.role = '',
    this.admin = false,
    this.limited = false,
    this.scroll = true,
  });
  final String title, name, role;
  final List<CampusDestination> destinations, secondary;
  final List<Widget> actions;
  final Widget child;
  final VoidCallback onLogout;
  final VoidCallback? onProfile;
  final ValueChanged<HomeSection>? onHomeSection;
  final VoidCallback? onHomeRefresh;
  final bool admin, limited, scroll;

  Widget sidebar(BuildContext context) => Material(
    color: CampusColors.surface,
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        children: [
          const Align(alignment: Alignment.centerLeft, child: CampusBrand()),
          if (admin) ...[
            const SizedBox(height: 16),
            const Text('ADMINISTRATION', style: HomeStyle.eyebrow),
          ],
          const SizedBox(height: 24),
          for (final d in destinations)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                minTileHeight: 48,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(d.icon, size: 22),
                title: Text(
                  d.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selected: d.selected,
                onTap: () {
                  if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                    Navigator.pop(context);
                  }
                  d.onTap();
                },
              ),
            ),
          if (secondary.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'DISCOVER',
              style: TextStyle(
                fontSize: 10,
                color: campusMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            for (final d in secondary)
              ListTile(
                leading: Icon(d.icon, size: 20),
                title: Text(d.label, style: const TextStyle(fontSize: 13)),
                onTap: () {
                  if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                    Navigator.pop(context);
                  }
                  d.onTap();
                },
              ),
          ],
          const Divider(height: 40),
          ListTile(
            key: const ValueKey('account-profile'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            leading: MemberAvatar(name, radius: 18),
            title: Text(
              name,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              role,
              style: const TextStyle(fontSize: 11, color: campusMuted),
            ),
            trailing: onProfile == null
                ? null
                : const Icon(Icons.chevron_right, size: 18),
            onTap: onProfile == null
                ? null
                : () {
                    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                      Navigator.pop(context);
                    }
                    onProfile!();
                  },
          ),
          if (onProfile == null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Log out'),
            ),
          ],
        ],
      ),
    ),
  );

  Widget memberNavigation(double width, int selected) => SafeArea(
    top: false,
    child: NavigationBar(
      selectedIndex: selected < 0 ? 0 : selected,
      onDestinationSelected: (i) => destinations[i].onTap(),
      destinations: [
        for (final d in destinations)
          NavigationDestination(
            icon: Icon(d.icon),
            label: width < 360 && d.label == 'Communities' ? 'Groups' : d.label,
            tooltip: d.label,
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final desktop = c.maxWidth >= 1100;
      final rail = c.maxWidth >= 700 && !desktop && !limited;
      final showSidebar = desktop && !limited;
      final selected = destinations.indexWhere((d) => d.selected);
      final body = scroll
          ? SingleChildScrollView(
              key: PageStorageKey('workspace-$title'),
              padding: EdgeInsets.all(desktop ? 32 : 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: child,
                ),
              ),
            )
          : child;
      final onSection = onHomeSection;
      if (onSection != null) {
        // Keep the approved full-width Home masthead and all workspace routes.
        final inlineLinks =
            c.maxWidth >= 950 &&
            MediaQuery.textScalerOf(context).scale(16) <= 21;
        final menuItems = [
          if (desktop) ...destinations.where((d) => !d.selected),
          ...secondary,
        ];
        return Scaffold(
          backgroundColor: HomeStyle.paper,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Material(
                  color: HomeStyle.card,
                  shape: const Border(
                    bottom: BorderSide(color: HomeStyle.line),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1264),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: desktop ? 36 : 12,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: CampusBrand(),
                              ),
                            ),
                            if (inlineLinks)
                              for (final section in HomeSection.values)
                                TextButton(
                                  onPressed: () => onSection(section),
                                  style: TextButton.styleFrom(
                                    foregroundColor: HomeStyle.navy,
                                  ),
                                  child: Text(section.label),
                                ),
                            ...actions,
                            if (desktop && onProfile != null)
                              IconButton(
                                tooltip: 'Open profile',
                                onPressed: onProfile,
                                icon: MemberAvatar(
                                  name,
                                  radius: 17,
                                  backgroundColor: HomeStyle.tint,
                                  foregroundColor: HomeStyle.navy,
                                ),
                              ),
                            PopupMenuButton<VoidCallback>(
                              tooltip: 'Account and shortcuts',
                              icon: const Icon(Icons.more_horiz),
                              onSelected: (action) => action(),
                              itemBuilder: (_) => [
                                if (c.maxWidth < 700 && onHomeRefresh != null)
                                  PopupMenuItem(
                                    value: onHomeRefresh,
                                    child: const Text('Refresh overview'),
                                  ),
                                for (final d in menuItems)
                                  PopupMenuItem(
                                    value: d.onTap,
                                    child: Text(d.label),
                                  ),
                                if (!desktop && onProfile != null)
                                  PopupMenuItem(
                                    value: onProfile,
                                    child: const Text('Profile'),
                                  ),
                                if (onProfile == null)
                                  PopupMenuItem(
                                    value: onLogout,
                                    child: const Text('Log out'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
          bottomNavigationBar: desktop
              ? null
              : NavigationBarTheme(
                  data: NavigationBarTheme.of(context).copyWith(
                    indicatorColor: HomeStyle.tint,
                    backgroundColor: HomeStyle.card,
                  ),
                  child: memberNavigation(c.maxWidth, selected),
                ),
        );
      }
      return Scaffold(
        drawer: admin && !showSidebar && !rail
            ? Drawer(
                child: Builder(
                  builder: (drawerContext) => sidebar(drawerContext),
                ),
              )
            : null,
        body: Row(
          children: [
            if (showSidebar)
              SizedBox(width: admin ? 240 : 232, child: sidebar(context)),
            if (rail)
              NavigationRail(
                scrollable: true,
                selectedIndex: selected < 0 ? 0 : selected,
                onDestinationSelected: (i) => destinations[i].onTap(),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      label: Text(d.label),
                    ),
                ],
              ),
            Expanded(
              child: Column(
                children: [
                  AppBar(
                    automaticallyImplyLeading: false,
                    leading: admin && !showSidebar && !rail
                        ? Builder(
                            builder: (c) => IconButton(
                              tooltip: 'Open administration navigation',
                              onPressed: () => Scaffold.of(c).openDrawer(),
                              icon: const Icon(Icons.menu),
                            ),
                          )
                        : null,
                    title: showSidebar
                        ? Text(title)
                        : Row(
                            children: [
                              Image.asset(
                                HomeStyle.logo,
                                width: 32,
                                height: 38,
                                semanticLabel: 'Riphah International University, Sahiwal Campus',
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                    toolbarHeight: desktop ? 80 : 64,
                    actions: [
                      ...actions,
                      if (!showSidebar)
                        PopupMenuButton<String>(
                          tooltip: 'Account and shortcuts',
                          onSelected: (v) {
                            if (v == 'profile') {
                              onProfile?.call();
                            } else if (v == 'logout') {
                              onLogout();
                            } else {
                              secondary[int.parse(v)].onTap();
                            }
                          },
                          itemBuilder: (_) => [
                            for (var i = 0; i < secondary.length; i++)
                              PopupMenuItem(
                                value: '$i',
                                child: Text(secondary[i].label),
                              ),
                            if (onProfile != null)
                              const PopupMenuItem(
                                value: 'profile',
                                child: Text('Profile'),
                              )
                            else
                              const PopupMenuItem(
                                value: 'logout',
                                child: Text('Log out'),
                              ),
                          ],
                          icon: const Icon(Icons.more_horiz),
                        ),
                      if (showSidebar && onProfile != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, right: 24),
                          child: IconButton(
                            tooltip: 'Open profile',
                            onPressed: onProfile,
                            icon: MemberAvatar(name, radius: 18),
                          ),
                        ),
                    ],
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: admin || showSidebar || rail || limited
            ? null
            : memberNavigation(c.maxWidth, selected),
      );
    },
  );
}
