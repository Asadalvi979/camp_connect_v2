import '../backend/academic_catalog.dart';
import 'academic_selectors.dart';
import '../backend/campus_backend.dart';

import 'package:flutter/material.dart';

import 'ui_components.dart';
import 'community_photos.dart';

const communityIcons = <String, IconData>{
  'groups': Icons.groups_outlined,
  'school': Icons.school_outlined,
  'code': Icons.code,
  'career': Icons.work_outline,
  'sports': Icons.sports_soccer,
  'book': Icons.menu_book_outlined,
};

class CommunityIdentity extends StatelessWidget {
  const CommunityIdentity({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: CampusColors.tint,
    foregroundColor: campusPrimary,
    child: data['imagePath'] is String
        ? CommunityArtwork(path: data['imagePath'], label: 'Community image')
        : Icon(communityIcons[data['icon']] ?? Icons.groups_outlined),
  );
}

class CommunityArtwork extends StatelessWidget {
  const CommunityArtwork({super.key, required this.path, required this.label});
  final String path, label;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: StoredPostPhoto(
      key: ValueKey(path),
      path: path,
      load: loadCommunityArtwork,
    ),
  );
}

class CommunityEditor extends StatefulWidget {
  const CommunityEditor({
    super.key,
    this.suggestion,
    this.record,
    this.repository = const CatalogRepository(),
  });
  final Map<String, dynamic>? suggestion;
  final CampusRow? record;
  final CatalogRepository repository;
  @override
  State<CommunityEditor> createState() => _CommunityEditorState();
}

class _CommunityEditorState extends State<CommunityEditor> {
  final name = TextEditingController(),
      description = TextEditingController(),
      rules = TextEditingController();
  final form = GlobalKey<FormState>();
  CatalogItem? category, department;
  String audience = 'Campus', privacy = 'General', icon = 'groups';
  PostPhoto? image, cover;
  String? imagePath, coverPath;
  final decisionReason = TextEditingController();
  @override
  void initState() {
    super.initState();
    final original = widget.record?.data() ?? widget.suggestion ?? {};
    name.text = original['name'] ?? '';
    description.text = original['description'] ?? original['purpose'] ?? '';
    rules.text = original['rules'] ?? '';
    audience = original['audience'] ?? 'Campus';
    privacy = original['privacy'] ?? 'General';
    imagePath = original['imagePath'];
    coverPath = original['coverPath'];
    icon = original['icon'] ?? 'groups';
    if (original['categoryId'] != null) {
      category = CatalogItem.fromJson({
        'id': original['categoryId'],
        'kind': 'category',
        'name': original['category'] ?? 'Proposed category',
      });
    }
    if (original['departmentId'] != null) {
      department = CatalogItem.fromJson({
        'id': original['departmentId'],
        'kind': 'department',
        'name': original['department'],
      });
    }
  }

  int step = 0;
  bool busy = false;
  String? error;
  String? operationId;
  Map<String, dynamic> get values => {
    'name': name.text.trim(),
    'description': description.text.trim(),
    'categoryId': category?.id.value,
    'departmentId': audience == 'Department' ? department?.id.value : null,
    'audience': audience,
    'privacy': privacy,
    'icon': icon,
    'rules': rules.text.trim(),
  };
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    rules.dispose();
    decisionReason.dispose();
    super.dispose();
  }

  Widget artworkField({required bool isCover}) {
    final label = isCover ? 'cover' : 'image';
    final selection = isCover ? cover : image;
    final stored = isCover ? coverPath : imagePath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selection != null || stored != null)
          SizedBox(
            height: isCover ? 100 : 64,
            child: selection != null
                ? Semantics(
                    image: true,
                    label: 'Selected community $label',
                    child: PostPhotoImage(bytes: selection.bytes),
                  )
                : CommunityArtwork(
                    path: stored!,
                    label: 'Current community $label',
                  ),
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      try {
                        final chosen = await choosePostPhotos();
                        if (chosen.isEmpty || !mounted) return;
                        if (chosen.length != 1) {
                          throw CampusException(
                            'selection',
                            'Choose one community $label.',
                          );
                        }
                        final item = await PostPhoto.read(chosen.single);
                        if (mounted) {
                          setState(() {
                            if (isCover) {
                              cover = item;
                            } else {
                              image = item;
                            }
                            error = null;
                          });
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(
                            () => error = e is CampusException
                                ? e.message
                                : 'Unable to open that image.',
                          );
                        }
                      }
                    },
              child: Text('Choose community $label'),
            ),
            if (selection != null || stored != null)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        if (isCover) {
                          cover = null;
                          coverPath = null;
                        } else {
                          image = null;
                          imagePath = null;
                        }
                      }),
                child: Text('Remove $label'),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> create() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    operationId ??= campusStore.collection('communities').doc().id;
    try {
      final id =
          widget.record?.id ??
          communityCreationId(
            campusAuth.currentUser!.id,
            widget.suggestion?['id'] ?? operationId!,
          );
      final community = {
        ...values,
        'operationId': operationId,
        'imagePath': image == null
            ? imagePath
            : await stageCommunityArtwork(id, image!),
        'coverPath': cover == null
            ? coverPath
            : await stageCommunityArtwork(id, cover!),
      };
      if (widget.suggestion != null) {
        await campusAction('reviewSuggestion', {
          'id': widget.suggestion!['id'],
          'decision': 'approve',
          'reason': decisionReason.text.trim(),
          'community': community,
        });
      } else if (widget.record != null) {
        await campusAction('updateCommunity', {
          ...community,
          'communityId': widget.record!.id,
          'revision': widget.record!['revision'] ?? 1,
        });
      } else {
        await campusAction('createCommunity', community);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is CampusException
              ? e.message
              : 'Unable to create community. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    TextEditingController controller,
    String label,
    int max, {
    int lines = 1,
    bool required = true,
  }) => TextFormField(
    controller: controller,
    maxLength: max,
    minLines: lines,
    maxLines: lines,
    decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
    validator: (v) => required && (v ?? '').trim().isEmpty
        ? 'Enter ${label.toLowerCase()}.'
        : null,
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.record != null
              ? 'Edit community'
              : widget.suggestion != null
              ? 'Approve suggestion'
              : 'Create community',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Step ${step + 1} of 3',
                style: const TextStyle(
                  color: campusPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SectionHeading(
                [
                  'Basic details',
                  'Department & rules',
                  'Preview community',
                ][step],
                subtitle: [
                  'Give your campus community a clear identity.',
                  'Help members understand who the community is for.',
                  'Review what members will see before publishing.',
                ][step],
              ),
              LinearProgressIndicator(value: (step + 1) / 3),
              const SizedBox(height: 24),
              if (error != null) CampusNotice(error!, tone: NoticeTone.error),
              Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (step == 0) ...[
                      field(name, 'Community name', 100),
                      const SizedBox(height: 16),
                      field(description, 'Description', 1000, lines: 4),
                      const SizedBox(height: 16),
                      CatalogPicker(
                        kind: CatalogKind.category,
                        domain: 'community',
                        selected: category,
                        repository: widget.repository,
                        onChanged: (v) => setState(() => category = v),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Community icon',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in communityIcons.entries)
                            ChoiceChip(
                              avatar: Icon(entry.value, size: 20),
                              label: Text(
                                entry.key[0].toUpperCase() +
                                    entry.key.substring(1),
                              ),
                              selected: icon == entry.key,
                              onSelected: (_) =>
                                  setState(() => icon = entry.key),
                            ),
                        ],
                      ),
                    ],
                    if (step == 0) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Optional community artwork',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const Text(
                        'Choose artwork approved for the community directory.',
                      ),
                      artworkField(isCover: false),
                      artworkField(isCover: true),
                    ],
                    if (step == 1) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: audience,
                        decoration: const InputDecoration(
                          labelText: 'Audience',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Campus',
                            child: Text('Campus-wide'),
                          ),
                          DropdownMenuItem(
                            value: 'Department',
                            child: Text('Department-specific'),
                          ),
                        ],
                        onChanged: (v) => setState(() => audience = v!),
                      ),
                      if (audience == 'Department')
                        CatalogPicker(
                          kind: CatalogKind.department,
                          selected: department,
                          repository: widget.repository,
                          onChanged: (v) => setState(() => department = v),
                        ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: privacy,
                        decoration: const InputDecoration(labelText: 'Privacy'),
                        items: const [
                          DropdownMenuItem(
                            value: 'General',
                            child: Text('Open membership'),
                          ),
                          DropdownMenuItem(
                            value: 'Private',
                            child: Text('Approval required'),
                          ),
                        ],
                        onChanged: (v) => setState(() => privacy = v!),
                      ),
                      const SizedBox(height: 16),
                      field(rules, 'Community rules', 2000, lines: 5),
                      if (widget.suggestion != null)
                        field(decisionReason, 'Review reason', 500),
                      const Text(
                        'For example: be respectful, avoid spam, and keep discussions relevant.',
                        style: TextStyle(color: campusMuted),
                      ),
                    ],
                    if (step == 2)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (cover != null || coverPath != null)
                                SizedBox(
                                  height: 120,
                                  child: cover != null
                                      ? PostPhotoImage(bytes: cover!.bytes)
                                      : CommunityArtwork(
                                          path: coverPath!,
                                          label: 'Community cover',
                                        ),
                                ),
                              if (image != null)
                                SizedBox(
                                  height: 64,
                                  child: PostPhotoImage(bytes: image!.bytes),
                                )
                              else
                                CommunityIdentity(
                                  data: {...values, 'imagePath': imagePath},
                                ),
                              const SizedBox(height: 16),
                              Text(
                                name.text.trim(),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  StatusPill(category?.name ?? 'Category'),
                                  StatusPill(
                                    audience == 'Department'
                                        ? department!.name
                                        : 'Campus-wide',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                description.text.trim(),
                                style: const TextStyle(height: 1.6),
                              ),
                              const Divider(height: 32),
                              Text(
                                'Community rules',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                rules.text.trim().isEmpty
                                    ? 'No additional rules provided.'
                                    : rules.text.trim(),
                                style: const TextStyle(height: 1.6),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                privacy == 'Private'
                                    ? 'Private · Approval required'
                                    : 'Open joining · Member discussions',
                                style: TextStyle(color: campusMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (step > 0) ...[
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              step--;
                              error = null;
                            }),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: busy
                          ? null
                          : () {
                              if (!form.currentState!.validate()) return;
                              if (step < 2) {
                                setState(() => step++);
                              } else {
                                create();
                              }
                            },
                      child: Text(
                        busy
                            ? 'Creating…'
                            : step == 2
                            ? (widget.record != null
                                  ? 'Save changes'
                                  : widget.suggestion != null
                                  ? 'Approve and create'
                                  : 'Create community')
                            : 'Continue',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
