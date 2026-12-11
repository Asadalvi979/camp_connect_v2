import '../local/bookmarks.dart';
import '../local/session.dart';
import '../local/store.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'profile_components.dart';
import 'resource_presentation.dart';
import 'campus_links.dart';
import 'ui_components.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});
  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  final uid = campusAuth.currentUser!.id;
  final searchController = TextEditingController();
  String scope = 'Library',
      search = '',
      department = 'All departments',
      subject = 'All subjects',
      type = 'All types';
  String program = 'All programs';
  int semester = 0, limit = 30;
  bool loadingSaved = false;
  String? savedError, cursor;
  final saved = <Map<String, dynamic>>[];
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadSaved({bool reset = false}) async {
    if (loadingSaved) return;
    setState(() {
      loadingSaved = true;
      savedError = null;
    });
    try {
      final offset = reset ? 0 : int.tryParse(cursor ?? '') ?? 0;
      final rows = await visibleBookmarks(
        DeviceSession.current,
        offset: offset,
      );
      if (mounted) {
        setState(() {
          if (reset) saved.clear();
          saved.addAll(
            rows.where((row) => !saved.any((old) => old['id'] == row['id'])),
          );
          cursor = rows.length == 30 ? (offset + 30).toString() : null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => savedError = e is CampusException
              ? e.message
              : 'Could not load saved resources. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => loadingSaved = false);
    }
  }

  Future<void> open(Map<String, dynamic> data) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResourceDetailPage(id: data['id'])),
    );
    if (mounted && scope == 'Saved resources') await loadSaved(reset: true);
  }

  Widget listing(List<Map<String, dynamic>> docs, {required bool more}) {
    final departments =
        docs
            .map((d) => (d['department'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final subjects =
        docs
            .map((d) => (d['subject'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final matches = docs
        .where(
          (d) => d['unavailable'] == true
              ? (search.isEmpty &&
                    semester == 0 &&
                    department == 'All departments' &&
                    subject == 'All subjects' &&
                    type == 'All types' &&
                    program == 'All programs')
              : (semester == 0 || d['semester'] == semester) &&
                    (program == 'All programs' || d['course'] == program) &&
                    (department == 'All departments' ||
                        d['department'] == department) &&
                    (subject == 'All subjects' || d['subject'] == subject) &&
                    (type == 'All types' || (d['type'] ?? 'Other') == type) &&
                    '${d['title']} ${d['description']} ${d['course']} ${d['subject'] ?? ''} ${d['department'] ?? ''} ${(d['tags'] as List? ?? []).join(' ')}'
                        .toLowerCase()
                        .contains(search),
        )
        .toList();
    Widget dropdown(
      String label,
      String value,
      List<String> values,
      ValueChanged<String> change,
    ) => DropdownButtonFormField<String>(
      key: ValueKey('$scope:$label:$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final v in {...values, value})
          DropdownMenuItem(
            value: v,
            child: Text(v, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) => setState(() => change(v!)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final filters = Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: c.maxWidth < 500 ? c.maxWidth : 180,
                  child: dropdown('Program', program, [
                    'All programs',
                    ...docs
                        .map((d) => (d['course'] ?? '').toString())
                        .where((v) => v.isNotEmpty)
                        .toSet(),
                  ], (v) => program = v),
                ),
                SizedBox(
                  width: c.maxWidth < 500 ? c.maxWidth : 220,
                  child: dropdown('Department', department, [
                    'All departments',
                    ...departments,
                  ], (v) => department = v),
                ),
                SizedBox(
                  width: c.maxWidth < 500 ? c.maxWidth : 220,
                  child: dropdown('Subject', subject, [
                    'All subjects',
                    ...subjects,
                  ], (v) => subject = v),
                ),
                SizedBox(
                  width: c.maxWidth < 500 ? c.maxWidth : 200,
                  child: dropdown('Resource type', type, [
                    'All types',
                    ...resourceTypes,
                  ], (v) => type = v),
                ),
                SizedBox(
                  width: c.maxWidth < 500 ? c.maxWidth : 180,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('$scope:$semester'),
                    initialValue: semester,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Semester'),
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('All semesters'),
                      ),
                      for (var i = 1; i <= 8; i++)
                        DropdownMenuItem(value: i, child: Text('Semester $i')),
                    ],
                    onChanged: (v) => setState(() => semester = v!),
                  ),
                ),
              ],
            );
            final count = [
              program != 'All programs',
              department != 'All departments',
              subject != 'All subjects',
              type != 'All types',
              semester != 0,
            ].where((v) => v).length;
            return c.maxWidth < 600
                ? ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text('Filters ($count)'),
                    leading: const Icon(Icons.tune),
                    children: [filters, const SizedBox(height: 12)],
                  )
                : filters;
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() {
              program = 'All programs';
              department = 'All departments';
              subject = 'All subjects';
              type = 'All types';
              semester = 0;
              search = '';
              searchController.clear();
            }),
            child: const Text('Clear filters'),
          ),
        ),
        Text(
          '${matches.length} resources in loaded results',
          style: const TextStyle(color: campusMuted),
        ),
        const SizedBox(height: 14),
        if (matches.isEmpty)
          CampusNotice(
            scope == 'Saved resources'
                ? 'No saved resources match. Save a resource from its detail page or clear your filters.'
                : scope == 'My uploads'
                ? 'No uploads match. Share a resource or clear your filters.'
                : 'No resources match these filters. Try another search or load more.',
          ),
        CampusGrid(
          children: [
            for (final d in matches)
              if (d['unavailable'] == true)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Saved resource unavailable'),
                        const SizedBox(height: 8),
                        const Text(
                          'This listing was removed or is no longer shared.',
                        ),
                        TextButton(
                          onPressed: loadingSaved
                              ? null
                              : () async {
                                  try {
                                    await DeviceSession.current.bookmark(
                                      d['id'],
                                      false,
                                    );
                                    if (mounted) await loadSaved(reset: true);
                                  } catch (_) {
                                    if (mounted) {
                                      setState(
                                        () => savedError = 'Unable to remove bookmark. Try again.',
                                      );
                                    }
                                  }
                                },
                          child: const Text('Remove bookmark'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ResourceOverview(data: d, compact: true),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () => open(d),
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: const Text('View resource'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
        if (more)
          TextButton(
            onPressed: loadingSaved
                ? null
                : () => scope == 'Saved resources'
                      ? loadSaved()
                      : setState(() => limit += 30),
            child: const Text('Load more resources'),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Search and filters apply to loaded resources. Google Drive controls file access; saving adds a bookmark, not an offline download.',
            style: TextStyle(color: campusMuted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionHeading(
        'Your campus study library',
        subtitle: 'Find useful material, share what you know and keep your essentials close.',
      ),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ResourceEditor()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Share a resource'),
          ),
          for (final value in ['Library', 'My uploads', 'Saved resources'])
            ChoiceChip(
              label: Text(value),
              selected: scope == value,
              onSelected: (_) {
                setState(() {
                  scope = value;
                  limit = 30;
                  program = 'All programs';
                  department = 'All departments';
                  subject = 'All subjects';
                });
                if (value == 'Saved resources') loadSaved(reset: true);
              },
            ),
        ],
      ),
      const SizedBox(height: 20),
      TextField(
        controller: searchController,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Search loaded resources',
        ),
        onChanged: (v) => setState(() => search = v.trim().toLowerCase()),
      ),
      const SizedBox(height: 16),
      if (scope == 'Saved resources') ...[
        if (loadingSaved) const LinearProgressIndicator(),
        if (savedError != null)
          CampusNotice(savedError!, tone: NoticeTone.error),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: loadingSaved ? null : () => loadSaved(reset: true),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Refresh saved resources'),
          ),
        ),
        TextButton(
          onPressed: loadingSaved
              ? null
              : () async {
                  setState(() => loadingSaved = true);
                  try {
                    await importBookmarks(DeviceSession.current);
                  } catch (e) {
                    if (mounted) {
                      setState(
                        () => savedError = e is LocalFailure
                            ? e.message
                            : 'Import interrupted. You can resume it.',
                      );
                    }
                    return;
                  } finally {
                    if (mounted) setState(() => loadingSaved = false);
                  }
                  if (mounted) await loadSaved(reset: true);
                },
          child: const Text('Import my earlier saved resources'),
        ),
        TextButton(
          onPressed: () async {
            try {
              final items = await DeviceSession.current.inventory();
              if (!context.mounted) return;
              await showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Downloads on this device'),
                  content: items.isEmpty
                      ? const Text('No managed files on this device.')
                      : SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final item in items)
                                ListTile(
                                  title: Text(item.filename),
                                  subtitle: Text(
                                    '${item.state} · ${item.bytes} bytes',
                                  ),
                                ),
                            ],
                          ),
                        ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            } catch (e) {
              if (mounted) setState(() => savedError = localFailure(e).message);
            }
          },
          child: const Text('Downloads on this device'),
        ),
        listing(saved, more: cursor != null),
      ] else
        StreamBuilder<CampusRows>(
          stream:
              (scope == 'My uploads'
                      ? campusStore
                            .collection('resources')
                            .where('authorId', isEqualTo: uid)
                      : campusStore.collection('resources'))
                  .where('status', isEqualTo: 'Published')
                  .orderBy('createdAt', descending: true)
                  .limit(limit)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return CampusNotice(
                'Could not load resources. Check your connection and retry.',
                tone: NoticeTone.error,
                action: TextButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            return listing([
              for (final doc in snapshot.data!.docs)
                {...doc.data(), 'id': doc.id},
            ], more: snapshot.data!.docs.length >= limit);
          },
        ),
    ],
  );
}

class ResourceDetailPage extends StatefulWidget {
  const ResourceDetailPage({super.key, required this.id});
  final String id;
  @override
  State<ResourceDetailPage> createState() => _ResourceDetailPageState();
}

class _ResourceDetailPageState extends State<ResourceDetailPage> {
  bool busy = false;
  String? error;
  final uid = campusAuth.currentUser!.id;
  Future<bool> call(String name, Map<String, dynamic> data) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (name == 'localBookmark') {
        await DeviceSession.current.bookmark(widget.id, data['saved'] == true);
      } else {
        await campusAction(name, data);
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Unable to complete this action. Try again.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> author() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = Map<String, dynamic>.from(
        (await campusAction('getResourceAuthor', {'id': widget.id})),
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Uploader profile')),
              body: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      CampusProfileHeader(
                        name: data['name'],
                        role: data['category'],
                        department: data['department'],
                        jobTitle: data['jobTitle'],
                        company: data['company'],
                      ),
                      const SizedBox(height: 20),
                      ProfileSection(
                        title: 'About',
                        icon: Icons.person_outline,
                        child: Text(
                          data['bio'].toString().isEmpty
                              ? 'No introduction added yet.'
                              : data['bio'],
                        ),
                      ),
                      ProfileSection(
                        title: 'Skills',
                        icon: Icons.auto_awesome_outlined,
                        child: Text(
                          data['skills'].toString().isEmpty
                              ? 'No skills added yet.'
                              : data['skills'],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Uploader profile unavailable.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> report() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _ResourceReport(id: widget.id),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report recorded for administrator review.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Resource details')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: StreamBuilder<CampusRecord>(
          stream: campusStore
              .collection('resources')
              .doc(widget.id)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData && !snapshot.hasError) {
              return const CampusLoading();
            }
            final d = snapshot.data?.data();
            if (snapshot.hasError || d == null || d['status'] != 'Published') {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CampusNotice(
                      'This resource is unavailable, or your connection could not load it.',
                    ),
                    if (error != null)
                      CampusNotice(error!, tone: NoticeTone.error),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (await call('localBookmark', {
                                    'id': widget.id,
                                    'saved': false,
                                  }) &&
                                  context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Bookmark removed.'),
                                  ),
                                );
                              }
                            },
                      child: const Text('Remove bookmark'),
                    ),
                  ],
                ),
              );
            }
            final url = d['url'];
            final file = url is String && validDriveResource(url)
                ? campusHttpsLink(url)
                : null;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: ResourceOverview(data: d),
                  ),
                ),
                const SizedBox(height: 16),
                if (busy) const LinearProgressIndicator(),
                if (error != null) CampusNotice(error!, tone: NoticeTone.error),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    if (file == null)
                      const CampusNotice(
                        'No usable Google Drive file link has been shared for this resource.',
                      )
                    else
                      FilledButton.icon(
                        onPressed: () async {
                          try {
                            final fresh =
                                (await campusStore
                                        .collection('resources')
                                        .doc(widget.id)
                                        .get())
                                    .data();
                            final url = fresh?['url'];
                            if (fresh?['status'] != 'Published' ||
                                url is! String ||
                                !validDriveResource(url)) {
                              throw const CampusException(
                                'not-found',
                                'This resource is unavailable.',
                              );
                            }
                            if (context.mounted) {
                              await openCampusLink(
                                context,
                                campusHttpsLink(url)!,
                                failureMessage: 'Could not open Google Drive.',
                              );
                            }
                          } catch (_) {
                            if (mounted) {
                              setState(
                                () => error = 'Cannot verify access to this resource. Try again.',
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Open resource'),
                      ),
                    FutureBuilder<List<String>>(
                      future: Future.sync(
                        () => DeviceSession.current.bookmarks(),
                      ),
                      builder: (context, saved) {
                        final selected =
                            saved.data?.contains(widget.id) == true;
                        return OutlinedButton.icon(
                          onPressed: busy || !saved.hasData
                              ? null
                              : () => call('localBookmark', {
                                  'id': widget.id,
                                  'saved': !selected,
                                }),
                          icon: Icon(
                            selected ? Icons.bookmark : Icons.bookmark_border,
                          ),
                          label: Text(
                            saved.hasError
                                ? 'Bookmark unavailable'
                                : selected
                                ? 'Saved · Remove'
                                : 'Save resource',
                          ),
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      onPressed: busy ? null : author,
                      icon: const Icon(Icons.person_outline),
                      label: const Text('Uploader profile'),
                    ),
                    TextButton.icon(
                      onPressed: busy ? null : report,
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text('Report / broken link'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const CampusNotice(
                  'The file opens in Google Drive. If access is restricted, ask the uploader to share it with the intended students or report an access problem.',
                ),
                if (d['authorId'] == uid) ...[
                  const Divider(height: 40),
                  Text(
                    'Manage your upload',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ResourceEditor(id: widget.id, data: d),
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit resource'),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Remove resource?'),
                                    content: const Text(
                                      'This removes the listing, not the file on Google Drive.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c, false),
                                        child: const Text('Keep resource'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        child: const Text('Remove'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true &&
                                    await call('removeResource', {
                                      'id': widget.id,
                                    }) &&
                                    context.mounted) {
                                  Navigator.pop(context);
                                }
                              },
                        child: const Text('Remove resource'),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}

class ResourceEditor extends StatefulWidget {
  const ResourceEditor({super.key, this.id, this.data});
  final String? id;
  final Map<String, dynamic>? data;
  @override
  State<ResourceEditor> createState() => _ResourceEditorState();
}

class _ResourceEditorState extends State<ResourceEditor> {
  final form = GlobalKey<FormState>();
  late final id = widget.id ?? campusStore.collection('resources').doc().id;
  late final controllers = {
    for (final key in [
      'title',
      'description',
      'course',
      'department',
      'subject',
      'academicSession',
      'tags',
      'url',
    ])
      key: TextEditingController(
        text: key == 'tags'
            ? (widget.data?['tags'] as List? ?? []).join(', ')
            : widget.data?[key] ?? '',
      ),
  };
  late int semester = widget.data?['semester'] ?? 1;
  late String type = widget.data?['type'] ?? 'Notes';
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get payload => {
    'id': id,
    'semester': semester,
    'type': type,
    for (final e in controllers.entries)
      if (e.key != 'tags') e.key: e.value.text.trim(),
    'tags': controllers['tags']!.text
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList(),
  };
  Future<void> preview() async {
    if (!form.currentState!.validate()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        constraints: const BoxConstraints(maxWidth: 720),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Resource preview',
                style: Theme.of(c).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              ResourceOverview(
                data: {
                  ...payload,
                  'authorName': widget.data?['authorName'] ?? 'You',
                  'authorCategory': widget.data?['authorCategory'],
                  'createdAt': widget.data?['createdAt'] ?? DateTime.now(),
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Google Drive file link',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(controllers['url']!.text.trim()),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Keep editing'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(
                      widget.id == null ? 'Publish resource' : 'Save changes',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await campusAction('saveResource', payload);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Could not save. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.id == null ? 'Share resource' : 'Edit resource'),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const CampusNotice(
              'Upload your file to Google Drive and grant Viewer access to the intended students. Paste the file-sharing link below. CampConnect cannot verify Drive permissions. Only share material you have permission to distribute.',
            ),
            const SizedBox(height: 24),
            Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final e in controllers.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextFormField(
                        controller: e.value,
                        enabled: !busy,
                        maxLength: {
                          'title': 120,
                          'description': 1200,
                          'course': 30,
                          'department': 100,
                          'subject': 100,
                          'academicSession': 30,
                          'tags': 262,
                          'url': 2000,
                        }[e.key],
                        maxLines: e.key == 'description'
                            ? 4
                            : e.key == 'tags'
                            ? 2
                            : 1,
                        keyboardType: e.key == 'url'
                            ? TextInputType.url
                            : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: {
                            'title': 'Title',
                            'description': 'Description',
                            'course': 'Course / program (e.g. BSSE)',
                            'department': 'Department',
                            'subject': 'Subject',
                            'academicSession':
                                'Academic session (optional, e.g. F24)',
                            'tags': 'Tags (comma separated, optional)',
                            'url': 'Google Drive file link',
                          }[e.key],
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final v = (value ?? '').trim();
                          if (!['academicSession', 'tags'].contains(e.key) &&
                              v.isEmpty) {
                            return 'Required';
                          }
                          if (e.key == 'url' && !validDriveResource(v)) {
                            return 'Use an HTTPS Google Drive file link, not a folder.';
                          }
                          if (e.key == 'course' &&
                              !RegExp(r'^[A-Z][A-Z0-9 -]{1,29}$')
                                  .hasMatch(v.toUpperCase())) {
                            return 'Enter a valid program, e.g. BSSE.';
                          }
                          if (e.key == 'tags') {
                            final tags = v
                                .split(',')
                                .map((s) => s.trim())
                                .where((s) => s.isNotEmpty)
                                .toSet();
                            if (tags.length > 8 ||
                                tags.any((s) => s.length > 30)) {
                              return 'Use up to 8 tags, each at most 30 characters.';
                            }
                          }
                          return null;
                        },
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Resource type',
                    ),
                    items: [
                      for (final v in resourceTypes)
                        DropdownMenuItem(value: v, child: Text(v)),
                    ],
                    onChanged: busy ? null : (v) => setState(() => type = v!),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: semester,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Semester'),
                    items: [
                      for (var i = 1; i <= 8; i++)
                        DropdownMenuItem(value: i, child: Text('Semester $i')),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() => semester = v!),
                  ),
                  const SizedBox(height: 24),
                  if (busy) const LinearProgressIndicator(),
                  if (error != null)
                    CampusNotice(error!, tone: NoticeTone.error),
                  FilledButton(
                    onPressed: busy ? null : preview,
                    child: Text(busy ? 'Saving…' : 'Preview resource'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ResourceReport extends StatefulWidget {
  const _ResourceReport({required this.id});
  final String id;
  @override
  State<_ResourceReport> createState() => _ResourceReportState();
}

class _ResourceReportState extends State<_ResourceReport> {
  String reason = 'Broken link';
  final details = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    details.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (reason == 'Other' && details.text.trim().isEmpty) {
      setState(() => error = 'Describe the problem.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await campusAction('reportResource', {
        'id': widget.id,
        'reason':
            '$reason${details.text.trim().isEmpty ? '' : ': ${details.text.trim()}'}',
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is CampusException
              ? e.message
              : 'Unable to send report. Please retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('Report resource'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Problem'),
              items: [
                for (final v in [
                  'Broken link',
                  'Access denied',
                  'Incorrect information',
                  'Inappropriate content',
                  'Copyright concern',
                  'Other',
                ])
                  DropdownMenuItem(value: v, child: Text(v)),
              ],
              onChanged: busy ? null : (v) => setState(() => reason = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: details,
              enabled: !busy,
              maxLength: 450,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Details (optional)',
              ),
            ),
            if (error != null) CampusNotice(error!, tone: NoticeTone.error),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : send,
          child: const Text('Send report'),
        ),
      ],
    ),
  );
}
