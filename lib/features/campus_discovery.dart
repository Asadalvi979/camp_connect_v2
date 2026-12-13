import 'dart:async';

import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/campus_pages.dart';
import 'academic_selectors.dart';
import 'community_discussion.dart';
import 'people_directory.dart' show PublicMemberProfile;
import 'projects.dart';
import 'resources.dart';
import 'ui_components.dart';

class CampusDiscovery extends StatefulWidget {
  const CampusDiscovery({
    super.key,
    this.initial = 'People',
    this.choosing = false,
    this.peopleOnly = false,
  });
  final String initial;
  final bool choosing, peopleOnly;
  @override
  State<CampusDiscovery> createState() => _CampusDiscoveryState();
}

class _CampusDiscoveryState extends State<CampusDiscovery> {
  final text = TextEditingController();
  late String section = widget.initial;
  String role = '';
  AcademicSelection academics = const AcademicSelection();
  CampusPages? results;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    search();
  }

  void search() {
    debounce?.cancel();
    results?.dispose();
    final args = {
      'section': section,
      'term': text.text.trim(),
      'member_role': role,
      if (section == 'People')
        ...academics.ids.map((k, v) => MapEntry(k.replaceFirst('Id', ''), v)),
    };
    results = CampusPages(
      (after, size) => campusPage('campus_search', {
        ...args,
        'after_id': after?['id'],
        'page_size': size,
      }),
    );
  }

  void changed(String value) {
    debounce?.cancel();
    results?.dispose();
    setState(() => results = null);
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(search);
    });
  }

  @override
  void dispose() {
    debounce?.cancel();
    results?.dispose();
    text.dispose();
    super.dispose();
  }

  void open(CampusItem row) {
    if (widget.choosing) {
      Navigator.pop(context, row);
      return;
    }
    final page = switch (section) {
      'People' => PublicMemberProfile(member: row),
      'Communities' => CommunityDiscussion(
        communityId: row['id'],
        name: row['name'],
      ),
      'Projects' => ProjectDetail(id: row['id']),
      _ => ResourceDetailPage(id: row['id']),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final pager = results;
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.choosing && !widget.peopleOnly)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final category in [
                'People',
                'Communities',
                'Resources',
                'Projects',
              ])
                ChoiceChip(
                  label: Text(category),
                  selected: section == category,
                  onSelected: (_) => setState(() {
                    section = category;
                    role = '';
                    academics = const AcademicSelection();
                    search();
                  }),
                ),
            ],
          ),
        TextField(
          controller: text,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: widget.choosing
                ? 'Find a joined community'
                : 'Search campus',
            prefixIcon: const Icon(Icons.search),
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Clear filters',
              icon: const Icon(Icons.clear),
              onPressed: () => setState(() {
                text.clear();
                role = '';
                academics = const AcademicSelection();
                search();
              }),
            ),
          ),
          onChanged: changed,
        ),
      ],
    );
    final content = <Widget>[
      if (section == 'People')
        ExpansionTile(
          title: const Text('Member filters'),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final r in ['', 'Student', 'Alumni'])
                  ChoiceChip(
                    label: Text(r.isEmpty ? 'All members' : r),
                    selected: r == role,
                    onSelected: (_) => setState(() {
                      role = r;
                      academics = const AcademicSelection();
                      search();
                    }),
                  ),
              ],
            ),
            AcademicSelectors(
              value: academics,
              withSemester: role != 'Alumni',
              onChanged: (value) => setState(() {
                academics = value;
                search();
              }),
            ),
          ],
        ),
      if (pager == null)
        const LinearProgressIndicator()
      else
        ListenableBuilder(
          listenable: pager,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pager.busy) const CampusLoading(label: 'Searching campus…'),
              if (pager.error)
                CampusNotice(
                  pager.accessDenied
                      ? 'Your account no longer has access to campus search.'
                      : 'Search is unavailable. Check your connection.',
                  action: TextButton(
                    onPressed: pager.refresh,
                    child: const Text('Retry'),
                  ),
                ),
              if (!pager.busy && !pager.error && pager.rows.isEmpty)
                const EmptyPanel(
                  'No matching results',
                  'Try another name or clear the filters.',
                  icon: Icons.search_off,
                ),
              for (final row in pager.rows)
                Card(
                  child: ListTile(
                    key: ValueKey(row['id']),
                    title: Text(row['name'] ?? 'Campus member'),
                    subtitle: Text(
                      [
                        row['category'],
                        section == 'People'
                            ? row['department']
                            : row['privacy'],
                      ].whereType<String>().join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(row),
                  ),
                ),
              if (pager.more)
                TextButton(
                  onPressed: pager.busy ? null : pager.next,
                  child: const Text('Load more results'),
                ),
              if (pager.start != null)
                TextButton(
                  onPressed: () => pager.refresh(newest: true),
                  child: const Text('First results'),
                ),
            ],
          ),
        ),
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        if (!bounds.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [controls, ...content],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: bounds.maxHeight * .48),
              child: SingleChildScrollView(primary: false, child: controls),
            ),
            Expanded(
              child: ListView(key: ValueKey(section), children: content),
            ),
          ],
        );
      },
    );
  }
}

Future<CampusItem?> choosePostCommunity(BuildContext context) =>
    Navigator.push<CampusItem>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Choose a community')),
          body: const SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: CampusDiscovery(initial: 'Joined', choosing: true),
            ),
          ),
        ),
      ),
    );

void openCampusSearch(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Campus search')),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 790),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: CampusDiscovery(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
