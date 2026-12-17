import 'package:flutter/material.dart';

import '../features/ui_components.dart';
import 'member_home_style.dart';
import 'journal_tokens.dart';

class CampusDestination {
  const CampusDestination(
    this.label,
    this.icon,
    this.onTap, {
    this.selected = false,
    this.indicator,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  final Widget? indicator;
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
    this.secondary = const [],
    this.actions = const [],
    this.name = 'Campus member',
    this.role = '',
    this.admin = false,
    this.limited = false,
    this.scroll = true,
    this.focusCompact = false,
  });
  final String title, name, role;
  final List<CampusDestination> destinations, secondary;
  final List<Widget> actions;
  final Widget child;
  final VoidCallback onLogout;
  final VoidCallback? onProfile;
  final bool admin, limited, scroll, focusCompact;

  Widget navigation(BuildContext context, {bool drawer = false}) {
    void activate(VoidCallback action) {
      if (drawer) Navigator.pop(context);
      action();
    }

    Widget tile(CampusDestination d) => ListTile(
      selected:
          d.selected &&
          (!destinations.contains(d) || !secondary.any((s) => s.selected)),
      selectedTileColor: JournalTokens.selected,
      textColor: Colors.white,
      selectedColor: Colors.white,
      iconColor: Colors.white70,
      leading: d.indicator ?? Icon(d.icon, color: d.selected ? JournalTokens.highlight : null),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      minLeadingWidth: 24,
      horizontalTitleGap: 10,
      title: Text(
        d.label,
        maxLines: MediaQuery.textScalerOf(context).scale(16) > 22 ? null : 1,
        overflow: MediaQuery.textScalerOf(context).scale(16) > 22
            ? null
            : TextOverflow.ellipsis,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      minTileHeight: 48,
      onTap: () => activate(d.onTap),
    );
    return Material(
      color: JournalTokens.sidebar,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          children: [
            Row(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(3),
                  child: Image.asset(
                    HomeStyle.logo,
                    width: 32,
                    height: 38,
                    fit: BoxFit.contain,
                    semanticLabel: 'Riphah International University, Sahiwal',
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'CampConnect',
                    style: HomeStyle.heading(25, color: Colors.white),
                  ),
                ),
              ],
            ),
            if (admin)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Administration',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            const SizedBox(height: JournalTokens.gap),
            ...destinations.map(tile),
            if (secondary.isNotEmpty) const Divider(color: Colors.white30),
            ...secondary.map(tile),
            const Divider(color: Colors.white30),
            ListTile(
              key: const ValueKey('account-profile'),
              textColor: Colors.white,
              iconColor: Colors.white,
              title: Text(name),
              subtitle: Text(
                role,
                style: const TextStyle(color: Colors.white70),
              ),
              onTap: onProfile == null ? null : () => activate(onProfile!),
            ),
            if (onProfile == null)
              tile(CampusDestination('Log out', Icons.logout, onLogout)),
          ],
        ),
      ),
    );
  }

  Widget memberNavigation(BuildContext context, double width, int selected) =>
      SafeArea(
        top: false,
        child: NavigationBar(
          labelBehavior: MediaQuery.textScalerOf(context).scale(16) >= 26
              ? NavigationDestinationLabelBehavior.alwaysHide
              : NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: selected < 0 ? 0 : selected,
          onDestinationSelected: (i) => destinations[i].onTap(),
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: d.indicator ?? Icon(d.icon),
                label: width < 360 && d.label == 'Communities'
                    ? 'Groups'
                    : d.label,
                tooltip: d.label,
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final compactThread = focusCompact && c.maxWidth < JournalTokens.compact;
      final desktop = c.maxWidth >= JournalTokens.wide && MediaQuery.textScalerOf(context).scale(16) <= 24;
      final rail = c.maxWidth >= JournalTokens.compact && !desktop && !limited;
      final showSidebar = desktop && !limited;
      final drawer = !compactThread && !limited && !showSidebar && !rail;
      final railItems = [...destinations, ...secondary];
      final railIndex = railItems.lastIndexWhere((d) => d.selected);
      final selected = destinations.indexWhere((d) => d.selected);
      final body = scroll
          ? SingleChildScrollView(
              key: PageStorageKey('workspace-$title'),
              padding: EdgeInsets.all(desktop ? 24 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: JournalTokens.workspaceWidth,
                  ),
                  child: child,
                ),
              ),
            )
          : child;
      return Scaffold(
        drawer: drawer
            ? Drawer(
                child: Builder(
                  builder: (drawerContext) =>
                      navigation(drawerContext, drawer: true),
                ),
              )
            : null,
        body: Row(
          children: [
            if (showSidebar)
              SizedBox(
                width: admin
                    ? JournalTokens.adminSidebarWidth
                    : JournalTokens.sidebarWidth,
                child: navigation(context),
              ),
            if (rail)
              NavigationRail(
                scrollable: true,
                selectedIndex: railIndex < 0 ? null : railIndex,
                onDestinationSelected: (i) => railItems[i].onTap(),
                backgroundColor: JournalTokens.sidebar,
                indicatorColor: JournalTokens.selected,
                selectedIconTheme: const IconThemeData(
                  color: JournalTokens.highlight,
                ),
                unselectedIconTheme: const IconThemeData(color: Colors.white70),
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: JournalTokens.surface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        HomeStyle.logo,
                        width: 35,
                        height: 39,
                        fit: BoxFit.contain,
                        semanticLabel: 'Riphah Sahiwal',
                      ),
                    ),
                  ),
                ),
                minWidth: JournalTokens.rail,
                labelType: NavigationRailLabelType.none,
                destinations: [
                  for (final d in railItems)
                    NavigationRailDestination(
                      icon: Tooltip(message: d.label, child: d.indicator ?? Icon(d.icon)),
                      label: Text(d.label),
                    ),
                ],
              ),
            Expanded(
              child: Column(
                children: [
                  if (!compactThread) AppBar(
                    automaticallyImplyLeading: false,
                    leading: drawer
                        ? Builder(
                            builder: (c) => IconButton(
                              tooltip: admin
                                  ? 'Open administration navigation'
                                  : 'Open campus navigation',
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
                    toolbarHeight: 56,
                    actions: [
                      ...actions,
                      if (limited || admin && rail)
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
                  Expanded(child: SafeArea(top:compactThread,left:false,right:false,bottom:false,child:body)),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: compactThread || admin || showSidebar || rail || limited
            ? null
            : memberNavigation(context, c.maxWidth, selected),
      );
    },
  );
}
