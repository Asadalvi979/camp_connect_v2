import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui_components.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});
  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  String search = '', course = 'All courses';
  int semester = 0, limit = 30;
  bool busy = false;
  String? error;
  Future<bool> call(String name, Map<String, dynamic> data) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseFunctions.instance.httpsCallable(name).call(data);
      return true;
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseException
              ? e.message
              : 'Request failed. Please retry.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([QueryDocumentSnapshot<Map<String, dynamic>>? doc]) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ResourceEditor(id: doc?.id, data: doc?.data()),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Resource saved.')));
    }
  }

  Future<void> report(String id) async {
    String reason = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report resource'),
        content: TextField(
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason, e.g. broken link or inappropriate content',
          ),
          onChanged: (v) => reason = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reason.trim().isNotEmpty) {
                Navigator.pop(context, reason.trim());
              }
            },
            child: const Text('Report'),
          ),
        ],
      ),
    );
    if (result != null &&
        await call('reportResource', {'id': id, 'reason': result}) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report sent to administrators.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 20),
      Text('Study resources', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Discover notes and study material shared by your campus.'),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: busy ? null : () => edit(),
          icon: const Icon(Icons.add),
          label: const Text('Share a resource'),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Search loaded resources',
        ),
        onChanged: (v) => setState(() => search = v.toLowerCase().trim()),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          DropdownButton<int>(
            value: semester,
            items: [
              const DropdownMenuItem(value: 0, child: Text('All semesters')),
              for (int i = 1; i <= 8; i++)
                DropdownMenuItem(value: i, child: Text('Semester $i')),
            ],
            onChanged: (v) => setState(() => semester = v!),
          ),
          DropdownButton<String>(
            value: course,
            items: [
              for (final c in [
                'All courses',
                'BSSE',
                'BSCS',
                'BSAI',
                'PHARM-D',
                'Other',
              ])
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() => course = v!),
          ),
        ],
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: CampusNotice(error!, tone: NoticeTone.error),
        ),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('resources')
            .where('status', isEqualTo: 'Published')
            .orderBy('createdAt', descending: true)
            .limit(limit)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Could not load resources. Check your connection and retry.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          final filtered = docs.where((doc) {
            final d = doc.data();
            return (semester == 0 || d['semester'] == semester) &&
                (course == 'All courses' ||
                    (course == 'Other'
                        ? ![
                            'BSSE',
                            'BSCS',
                            'BSAI',
                            'PHARM-D',
                          ].contains(d['course'])
                        : d['course'] == course)) &&
                '${d['title']} ${d['description']} ${d['course']}'
                    .toLowerCase()
                    .contains(search);
          }).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No matching resources in the loaded results. Share one or load more.',
                  ),
                ),
              CampusGrid(
                children: [
                  for (final doc in filtered)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: CampusColors.tint,
                                  child: Icon(
                                    Icons.description_outlined,
                                    color: campusTeal,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    doc['title'],
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  enabled: !busy,
                                  onSelected: (v) async {
                                    if (v == 'edit') await edit(doc);
                                    if (v == 'report') await report(doc.id);
                                    if (v == 'remove' && context.mounted) {
                                      final yes = await showDialog<bool>(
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
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(c, true),
                                              child: const Text('Remove'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (yes == true) {
                                        await call('removeResource', {
                                          'id': doc.id,
                                        });
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (doc['authorId'] ==
                                        FirebaseAuth
                                            .instance
                                            .currentUser
                                            ?.uid) ...[
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'remove',
                                        child: Text('Remove'),
                                      ),
                                    ],
                                    const PopupMenuItem(
                                      value: 'report',
                                      child: Text('Report'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${doc['course']} · Semester ${doc['semester']}',
                              style: const TextStyle(color: campusTeal),
                            ),
                            const SizedBox(height: 8),
                            Text(doc['description']),
                            const SizedBox(height: 12),
                            Text(
                              'Shared by ${doc['authorName']}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed:
                                  (doc.data()['url'] as String? ?? '')
                                      .trim()
                                      .isEmpty
                                  ? null
                                  : () async {
                                      try {
                                        if (!await launchUrl(
                                          Uri.parse(doc['url']),
                                          mode: LaunchMode.externalApplication,
                                        )) {
                                          throw Exception();
                                        }
                                      } catch (_) {
                                        if (mounted) {
                                          setState(
                                            () => error = 'Unable to open Drive. Please try again.',
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.open_in_new),
                              label: Text(
                                (doc.data()['url'] as String? ?? '')
                                        .trim()
                                        .isEmpty
                                    ? 'Drive link not added'
                                    : 'Open in Google Drive',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (docs.length >= limit)
                TextButton(
                  onPressed: () => setState(() => limit += 30),
                  child: const Text('Load more resources'),
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Search and filters apply to loaded resources. Files open on Google Drive; access depends on the owner’s sharing permissions.',
                ),
              ),
            ],
          );
        },
      ),
    ],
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
  late final String id =
      widget.id ?? FirebaseFirestore.instance.collection('resources').doc().id;
  late final controllers = {
    for (final key in ['title', 'description', 'course', 'url'])
      key: TextEditingController(text: widget.data?[key] ?? ''),
  };
  late int semester = widget.data?['semester'] ?? 1;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseFunctions.instance.httpsCallable('saveResource').call({
        'id': id,
        'semester': semester,
        for (final e in controllers.entries) e.key: e.value.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseException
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
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Upload your notes to Google Drive, choose Share → General access → Anyone with the link → Viewer, then paste the file link below. Only share material you have permission to distribute.',
                ),
              ),
            ),
            const SizedBox(height: 20),
            Form(
              key: form,
              child: Column(
                children: [
                  for (final entry in controllers.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextFormField(
                        controller: entry.value,
                        enabled: !busy,
                        maxLength: entry.key == 'description'
                            ? 1200
                            : entry.key == 'url'
                            ? 2000
                            : entry.key == 'course'
                            ? 30
                            : 120,
                        maxLines: entry.key == 'description' ? 4 : 1,
                        decoration: InputDecoration(
                          labelText: {
                            'title': 'Title',
                            'description': 'Description',
                            'course': 'Course / program (e.g. BSSE)',
                            'url': 'Google Drive file link',
                          }[entry.key],
                        ),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: semester,
                    decoration: const InputDecoration(labelText: 'Semester'),
                    items: [
                      for (int i = 1; i <= 8; i++)
                        DropdownMenuItem(value: i, child: Text('$i')),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() => semester = v!),
                  ),
                  const SizedBox(height: 20),
                  if (error != null)
                    CampusNotice(error!, tone: NoticeTone.error),
                  FilledButton(
                    onPressed: busy ? null : save,
                    child: Text(busy ? 'Saving…' : 'Save resource'),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
