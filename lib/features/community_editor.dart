import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'ui_components.dart';

const communityCategories = [
  'Academic',
  'Programming',
  'Career',
  'Sports',
  'Society',
  'General',
];
const communityDepartments = [
  'All Departments',
  'BSSE',
  'BSCS',
  'BSAI',
  'BSIT',
  'BBA',
  'PHARMD',
  'DPT',
];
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
    foregroundColor: campusTeal,
    child: Icon(communityIcons[data['icon']] ?? Icons.groups_outlined),
  );
}

class CommunityEditor extends StatefulWidget {
  const CommunityEditor({super.key});
  @override
  State<CommunityEditor> createState() => _CommunityEditorState();
}

class _CommunityEditorState extends State<CommunityEditor> {
  final name = TextEditingController(),
      description = TextEditingController(),
      rules = TextEditingController();
  final form = GlobalKey<FormState>();
  String category = 'General', department = 'All Departments', icon = 'groups';
  int step = 0;
  bool busy = false;
  String? error;
  String? operationId;
  Map<String, dynamic> get values => {
    'name': name.text.trim(),
    'description': description.text.trim(),
    'category': category,
    'department': department,
    'icon': icon,
    'rules': rules.text.trim(),
  };
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    rules.dispose();
    super.dispose();
  }

  Future<void> create() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    operationId ??= FirebaseFirestore.instance
        .collection('communities')
        .doc()
        .id;
    try {
      await FirebaseFunctions.instance.httpsCallable('createCommunity').call({
        ...values,
        'operationId': operationId,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseException
              ? e.message ?? 'Unable to create community. Please retry.'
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
      appBar: AppBar(title: const Text('Create community')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Step ${step + 1} of 3',
                style: const TextStyle(
                  color: campusTeal,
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
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: [
                          for (final v in communityCategories)
                            DropdownMenuItem(value: v, child: Text(v)),
                        ],
                        onChanged: (v) => setState(() => category = v!),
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
                    if (step == 1) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: department,
                        decoration: const InputDecoration(
                          labelText: 'Department / course',
                        ),
                        items: [
                          for (final v in communityDepartments)
                            DropdownMenuItem(value: v, child: Text(v)),
                        ],
                        onChanged: (v) => setState(() => department = v!),
                      ),
                      const SizedBox(height: 16),
                      const CampusNotice(
                        'Department describes the community’s focus. All active campus members can still join.',
                      ),
                      const SizedBox(height: 20),
                      field(
                        rules,
                        'Community rules (optional)',
                        2000,
                        lines: 5,
                        required: false,
                      ),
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
                              CommunityIdentity(data: values),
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
                                  StatusPill(category),
                                  StatusPill(department),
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
                              const Text(
                                'Open joining · Member discussions',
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
                            ? 'Create community'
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
