import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../backend/campus_backend.dart';
import '../backend/campus_pages.dart';
import '../backend/academic_catalog.dart';
import '../local/session.dart';
import '../local/store.dart';
import 'academic_document.dart';
import 'academic_preview_native.dart'
    if (dart.library.js_interop) 'academic_preview_web.dart';
import 'academic_selectors.dart';
import 'resource_editor.dart';
import 'resource_presentation.dart';
import 'profile_components.dart';
import 'ui_components.dart';
export 'resource_editor.dart' show ResourceEditor;

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});
  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  final search = TextEditingController();
  String scope = 'Library', sort = 'newest';
  AcademicSelection selection = const AcademicSelection();
  CatalogItem? category;
  bool filters = false;
  CampusPages? pager;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    debounce?.cancel();
    pager?.dispose();
    final args = {
      'term': search.text.trim(),
      'sort': sort,
      'scope': scope,
      ...selection.ids,
      if (selection.offering != null)
        'offeringId': selection.offering!.id.value,
      if (category != null) 'categoryId': category!.id.value,
    };
    pager = CampusPages((after, limit) async {
      final result = await campusAction('resourceLibrary', {
        ...args,
        if (after != null)
          'cursor': {'time': after['stamp'], 'id': after['id']},
      });
      return [
        for (final raw in result['items'])
          <String, dynamic>{
            ...Fields.from(raw),
            'stamp': raw['createdAt'] ?? 0,
          },
        if (result['cursor'] != null) <String, dynamic>{},
      ];
    }, changes: communityAccessChanges('resources'));
  }

  void changed(String _) {
    debounce?.cancel();
    pager?.dispose();
    setState(() => pager = null);
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(reload);
    });
  }

  Future<void> syncEarlierBookmarks() async {
    final account = DeviceSession.current;
    try {
      for (final id in await account.bookmarks()) {
        await account.verify();
        if (!identical(account, DeviceSession.current)) throw fenced;
        try {
          await campusAction('setResourceSaved', {'id': id, 'saved': true});
        } on CampusException catch (e) {
          if (e.code != 'not-found') rethrow;
        }
      }
      if (mounted) {
        setState(reload);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Device bookmarks synced to your account.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bookmark sync interrupted. Retry to continue.'),
          ),
        );
      }
    }
  }

  void clear() {
    search.clear();
    category = null;
    selection = const AcademicSelection();
    sort = 'newest';
    setState(reload);
  }

  @override
  void dispose() {
    debounce?.cancel();
    pager?.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = pager;
    final active = [
      category,
      selection.department,
      selection.program,
      selection.semester,
      selection.offering,
    ].whereType<CatalogItem>().length;
    final toolbar = Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => filters = !filters),
          icon: const Icon(Icons.tune),
          label: Text(
            active == 0 ? 'Academic filters' : 'Academic filters ($active)',
          ),
        ),
        TextButton.icon(
          onPressed: () {
            sort = sort == 'newest' ? 'oldest' : 'newest';
            setState(reload);
          },
          icon: const Icon(Icons.sort),
          label: Text(sort == 'newest' ? 'Newest first' : 'Oldest first'),
        ),
        if (active > 0 || search.text.trim().isNotEmpty || sort != 'newest')
          TextButton(onPressed: clear, child: const Text('Clear filters')),
      ],
    );
    final searchField = TextField(
      controller: search,
      maxLength: 100,
      decoration: const InputDecoration(
        labelText: 'Search resources',
        prefixIcon: Icon(Icons.search),
        counterText: '',
      ),
      onChanged: changed,
    );
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading(
              'Academic resources',
              subtitle: 'Find course material shared by campus members.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Share a resource'),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ResourceEditor()),
                  );
                  if (mounted) setState(reload);
                },
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in [
                    'Library',
                    'My uploads',
                    'Saved resources',
                    'Downloads',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: scope == s,
                        onSelected: (_) {
                          scope = s;
                          setState(reload);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (scope == 'Downloads')
              const _ManagedInventory()
            else ...[
              if (scope == 'Saved resources')
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: syncEarlierBookmarks,
                    child: const Text('Sync earlier device bookmarks'),
                  ),
                ),
              LayoutBuilder(
                builder: (context, bounds) =>
                    bounds.maxWidth >=
                        740 * MediaQuery.textScalerOf(context).scale(14) / 14
                    ? Row(
                        children: [
                          Expanded(child: searchField),
                          const SizedBox(width: 12),
                          Flexible(child: toolbar),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [searchField, toolbar],
                      ),
              ),
              if (filters)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: AcademicSelectors(
                    resourceLayout: true,
                    value: selection,
                    withCourse: true,
                    leadingPicker: CatalogPicker(
                      kind: CatalogKind.category,
                      domain: 'resource',
                      selected: category,
                      onChanged: (c) {
                        category = c;
                        setState(reload);
                      },
                    ),
                    onChanged: (v) {
                      selection = v;
                      setState(reload);
                    },
                  ),
                ),
              if (p == null)
                const LinearProgressIndicator()
              else
                ListenableBuilder(
                  listenable: p,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (p.busy) const LinearProgressIndicator(),
                      if (p.error) ...[
                        const CampusNotice(
                          'Could not load academic resources.',
                        ),
                        TextButton(
                          onPressed: p.refresh,
                          child: const Text('Retry'),
                        ),
                      ],
                      if (!p.busy && !p.error && p.rows.isEmpty)
                        const CampusNotice(
                          'No resources match this selection.',
                        ),
                      for (final row in p.rows)
                        ResourceLibraryCard(
                          data: row,
                          onOpen: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ResourceDetailPage(id: row['id']),
                              ),
                            );
                            if (mounted) setState(reload);
                          },
                        ),
                      if (p.more)
                        TextButton(
                          onPressed: p.busy ? null : p.next,
                          child: const Text('Load more resources'),
                        ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ManagedInventory extends StatefulWidget {
  const _ManagedInventory();
  @override
  State<_ManagedInventory> createState() => _ManagedInventoryState();
}

class _ManagedInventoryState extends State<_ManagedInventory> {
  late Future<List<DownloadItem>> load = inventory();
  Future<List<DownloadItem>> inventory() async {
    final a = DeviceSession.current;
    for (final i in await a.inventory()) {
      final rec = await campusStore
          .collection('resources')
          .doc(i.resource)
          .get();
      await a.verify();
      if (rec.data()?['version'] != i.version ||
          !['Under Review', 'Published'].contains(rec.data()?['status'])) {
        await a.inspectDownload(i.resource, i.version, revoked: true);
      }
    }
    return a.inventory();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<DownloadItem>>(
    future: load,
    builder: (c, s) {
      if (s.hasError) {
        return Column(
          children: [
            const CampusNotice('Current file access could not be verified.'),
            TextButton(
              onPressed: () => setState(() => load = inventory()),
              child: const Text('Retry'),
            ),
          ],
        );
      }
      if (!s.hasData) return const LinearProgressIndicator();
      return Column(
        children: [
          if (s.data!.isEmpty)
            const CampusNotice('No managed downloads on this device.'),
          for (final i in s.data!)
            ListTile(
              title: Text(i.filename),
              subtitle: Text(switch (i.state) {
                'available' => 'Available on this device',
                'missing' => 'File missing on this device',
                'revoked' => 'Resource access restricted',
                'failed' => 'Download failed',
                _ => 'Download requested',
              }),
              onTap: i.state == 'revoked'
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ResourceDetailPage(id: i.resource),
                        ),
                      );
                      if (mounted) setState(() => load = inventory());
                    },
              trailing: IconButton(
                tooltip: 'Remove device copy',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  try {
                    await DeviceSession.current.removeCopy(
                      i.resource,
                      i.version,
                    );
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not remove the device copy.'),
                        ),
                      );
                    }
                  }
                  if (mounted) setState(() => load = inventory());
                },
              ),
            ),
        ],
      );
    },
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
  String? error, fileStatus;
  final uid = campusAuth.currentUser!.id;
  Future<bool> call(String name, Map<String, dynamic> data) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (name == 'localBookmark') {
        final account = DeviceSession.current;
        await campusAction('setResourceSaved', data);
        await account.verify();
        await account.bookmark(widget.id, data['saved'] == true);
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

  Future<void> fileAction(Fields row, String purpose) async {
    final account = DeviceSession.current;
    setState(() {
      busy = true;
      fileStatus = switch (purpose) {
        'download' => 'Downloading document…',
        'preview' => 'Opening PDF preview…',
        _ => 'Preparing document copy…',
      };
      error = null;
    });
    try {
      if (purpose == 'preview') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('PDF preview')),
              body: AcademicPdfPreview(resource: widget.id, version: row['version'] as String,
                size: row['bytes'] as int, digest: row['sha256'] as String, account: account),
            ),
          ),
        );
        return;
      }
      final bytes = await authorizedDocument(
        widget.id,
        row,
        purpose == 'export' ? 'open' : purpose,
        manage: purpose == 'download',
      );
      if (!mounted || !identical(DeviceSession.current, account)) return;
      if (purpose == 'export') {
        final exported = await exportDocument(
          documentName(row),
          documentMime[row['format']]!,
          bytes,
        );
        if (exported && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Copy exported.')));
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Download completed. File verified on this device.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : e is LocalFailure
              ? e.message
              : 'File unavailable. Check your connection or device storage and retry.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          fileStatus = null;
        });
      }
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
            if (snapshot.hasError ||
                d == null ||
                !['Published', 'Under Review'].contains(d['status'])) {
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
                if (busy) ...[
                  const LinearProgressIndicator(),
                  if (fileStatus != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(fileStatus!),
                      ),
                    ),
                ],
                if (error != null) CampusNotice(error!, tone: NoticeTone.error),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    if (d['fileAvailable'] != true)
                      const CampusNotice(
                        'Historical listing. A verified file is unavailable.',
                      )
                    else ...[
                      if (kIsWeb && d['format'] == 'pdf')
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => fileAction(d, 'preview'),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Preview PDF'),
                        ),
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () => fileAction(d, 'download'),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Download to this device'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => fileAction(d, 'export'),
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Export a copy'),
                      ),
                    ],
                    FutureBuilder<bool>(
                      future: campusStore
                          .collection('accounts/$uid/savedResources')
                          .doc(widget.id)
                          .get()
                          .then((r) => r.exists),
                      builder: (context, saved) {
                        final selected = saved.data == true;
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
                      label: const Text('Report resource'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (d['format'] != null)
                  Text(
                    '${d['format'].toString().toUpperCase()} · ${d['bytes']} bytes',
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
                                      'Campus members will lose access to future downloads.',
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
                                      'expectedRevision': d['revision'],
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

class _ResourceReport extends StatefulWidget {
  const _ResourceReport({required this.id});
  final String id;
  @override
  State<_ResourceReport> createState() => _ResourceReportState();
}

class _ResourceReportState extends State<_ResourceReport> {
  String reason = 'File unavailable';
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
                  'File unavailable',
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
