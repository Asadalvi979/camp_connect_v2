import 'dart:convert';

import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/campus_backend.dart' show CampusException;
import '../design/journal_tokens.dart';
import 'academic_selectors.dart';
import 'account_settings.dart' show AccountFieldsDialog;

class AcademicManagement extends StatefulWidget {
  const AcademicManagement({
    super.key,
    this.repository = const CatalogRepository(),
  });
  final CatalogRepository repository;
  @override
  State<AcademicManagement> createState() => _AcademicManagementState();
}

class _AcademicManagementState extends State<AcademicManagement> {
  CatalogKind kind = CatalogKind.department;
  final searchInput = TextEditingController();
  @override
  void dispose() {
    searchInput.dispose();
    super.dispose();
  }

  String search = '', filter = 'all', domain = '';
  int offset = 0;
  late Future<CatalogPage> page;
  String? message;
  void load() {
    page = widget.repository.list(
      kind,
      manage: true,
      search: search,
      state: filter,
      domain: kind == CatalogKind.category ? domain : '',
      offset: offset,
    );
  }

  void refresh({bool first = true}) => setState(() {
    if (first) offset = 0;
    load();
  });
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> edit([CatalogItem? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) =>
          CatalogEditor(kind: kind, item: item, repository: widget.repository),
    );
    if (saved == true && mounted) {
      setState(() {
        message = item == null
            ? 'Proposal saved. Review it before activation.'
            : 'Changes saved.';
        load();
      });
    }
  }

  Future<void> lifecycle(CatalogItem i) async {
    final verb = i.active ? 'Deactivate' : 'Activate';
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AccountFieldsDialog(
        title: '$verb ${i.name}?',
        fields: {
          i.active ? 'Reason for deactivation' : 'Approval reference or reason':
              '',
        },
      ),
    );
    if (values == null || !mounted) return;
    try {
      await widget.repository.write(i.active ? 'deactivate' : 'activate', {
        'id': i.id.value,
        'revision': i.revision,
      }, values.values.single);
      if (mounted) {
        setState(() {
          message = i.active
              ? 'Deactivated. Existing references were retained.'
              : 'Record activated.';
          load();
        });
      }
    } catch (e) {
      if (mounted) setState(() => message = catalogError(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CatalogPage>(
    future: page,
    builder: (context, snapshot) {
      final error = snapshot.error;
      if (error is CampusException && error.code == '42501') {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline),
              Text(error.message),
              TextButton(onPressed: refresh, child: const Text('Retry')),
            ],
          ),
        );
      }
      return catalogContent(context, snapshot);
    },
  );
  Widget catalogContent(
    BuildContext context,
    AsyncSnapshot<CatalogPage> snapshot,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Text(
            'Academic catalog',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () async {
                  final changed = await showDialog<bool>(
                    context: context,
                    builder: (_) =>
                        CatalogImport(repository: widget.repository),
                  );
                  if (changed == true && mounted) refresh();
                },
                child: const Text('Import records'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AcademicReviews(repository: widget.repository),
                  ),
                ),
                child: const Text('Assignment reviews'),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final k in CatalogKind.values)
            ChoiceChip(
              label: Text(k.plural),
              selected: k == kind,
              onSelected: (_) => setState(() {
                kind = k;
                offset = 0;
                message = null;
                load();
              }),
            ),
        ],
      ),
      const Divider(height: 32),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        runSpacing: 8,
        children: [
          Text(kind.plural, style: Theme.of(context).textTheme.titleLarge),
          FilledButton.icon(
            onPressed: edit,
            icon: const Icon(Icons.add),
            label: Text('Add ${kind.label.toLowerCase()}'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: searchInput,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          labelText: 'Search ${kind.plural.toLowerCase()}',
        ),
        onChanged: (v) {
          search = v;
          refresh();
        },
      ),
      Wrap(
        spacing: 12,
        children: [
          DropdownButton<String>(
            value: filter,
            items: [
              for (final k in ['all', 'active', 'inactive'])
                DropdownMenuItem(value: k, child: Text('Status · $k')),
            ],
            onChanged: (v) {
              if (v != null) {
                filter = v;
                refresh();
              }
            },
          ),
          if (kind == CatalogKind.category)
            DropdownButton<String>(
              value: domain,
              items: [
                for (final k in ['', ...categoryDomains])
                  DropdownMenuItem(
                    value: k,
                    child: Text(k.isEmpty ? 'All category types' : k),
                  ),
              ],
              onChanged: (v) {
                domain = v ?? '';
                refresh();
              },
            ),
        ],
      ),
      if (message != null) Semantics(liveRegion: true, child: Text(message!)),
      catalogRows(snapshot),
    ],
  );

  Widget catalogRows(AsyncSnapshot<CatalogPage> s) {
    if (s.connectionState != ConnectionState.done) {
      return const LinearProgressIndicator();
    }
    if (s.hasError) {
      return Column(
        children: [
          Text(catalogError(s.error)),
          TextButton(onPressed: refresh, child: const Text('Retry')),
        ],
      );
    }
    final result = s.requireData;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Text('No ${kind.plural.toLowerCase()} match this view.'),
                if (search.isNotEmpty || filter != 'all' || domain.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      searchInput.clear();
                      search = '';
                      domain = '';
                      filter = 'all';
                      refresh();
                    },
                    child: const Text('Clear filters'),
                  )
                else
                  TextButton(
                    onPressed: refresh,
                    child: const Text('Refresh catalog'),
                  ),
              ],
            ),
          ),
        for (final i in result.items)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: LayoutBuilder(
                builder: (c, limits) {
                  final info = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.name, style: Theme.of(c).textTheme.titleMedium),
                      Text(
                        [
                          if (i.code.isNotEmpty) i.code,
                          if (i.parentName.isNotEmpty) i.parentName,
                          if (i.domain.isNotEmpty) i.domain,
                          i.source == 'proposed'
                              ? 'Proposed'
                              : i.available
                              ? 'Active'
                              : i.active
                              ? 'Parent inactive'
                              : 'Inactive',
                          if (i.source == 'synthetic') 'Synthetic',
                        ].join(' · '),
                      ),
                    ],
                  );
                  final actions = Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => edit(i),
                        child: const Text('Edit'),
                      ),
                      TextButton(
                        onPressed: () => lifecycle(i),
                        child: Text(i.active ? 'Deactivate' : 'Activate'),
                      ),
                    ],
                  );
                  return limits.maxWidth > 540
                      ? Row(
                          children: [
                            Expanded(child: info),
                            actions,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [info, actions],
                        );
                },
              ),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            if (offset > 0)
              TextButton(
                onPressed: () {
                  offset -= 30;
                  refresh(first: false);
                },
                child: const Text('Previous'),
              ),
            if (result.more)
              TextButton(
                onPressed: () {
                  offset += 30;
                  refresh(first: false);
                },
                child: const Text('Next'),
              ),
          ],
        ),
      ],
    );
  }
}

class CatalogEditor extends StatefulWidget {
  const CatalogEditor({
    super.key,
    required this.kind,
    this.item,
    required this.repository,
  });
  final CatalogKind kind;
  final CatalogItem? item;
  final CatalogRepository repository;
  @override
  State<CatalogEditor> createState() => _CatalogEditorState();
}

class _CatalogEditorState extends State<CatalogEditor> {
  final form = GlobalKey<FormState>();
  late String name, code, description, order;
  String number = '', reason = '', domain = categoryDomains.first;
  String cmsCode = '', admissionYear = '', season = 'F';
  AcademicSelection selection = const AcademicSelection();
  CatalogItem? course;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final i = widget.item;
    name = i?.name ?? '';
    code = i?.code ?? '';
    cmsCode = i?.cmsCode ?? '';
    admissionYear = i?.admissionYear?.toString() ?? '';
    description = i?.description ?? '';
    order = (i?.order ?? 0).toString();
  }

  Widget field(
    String label,
    String initial,
    ValueChanged<String> set, {
    bool required = false,
    bool integer = false,
    int max = 100,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: initial,
      enabled: !busy,
      decoration: InputDecoration(labelText: label),
      keyboardType: integer ? TextInputType.number : TextInputType.text,
      validator: (v) => required && (v ?? '').trim().isEmpty
          ? 'This field is required.'
          : (v ?? '').length > max
          ? 'Use up to $max characters.'
          : integer && int.tryParse(v ?? '') == null
          ? 'Enter a whole number.'
          : null,
      onChanged: set,
    ),
  );
  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final k = widget.kind, i = widget.item;
    final data = <String, dynamic>{
      if (i != null) ...{
        'id': i.id.value,
        'revision': i.revision,
      } else ...{
        'kind': k.name,
        if (k == CatalogKind.category) 'domain': domain,
        if (k == CatalogKind.program)
          'parentId': selection.department?.id.value,
        if (k == CatalogKind.semester) ...{
          'parentId': selection.program?.id.value,
          'ordinal': int.parse(number),
        },
        if (k == CatalogKind.offering) ...{
          'parentId': selection.semester?.id.value,
          'courseId': course?.id.value,
        },
      },
      if (k == CatalogKind.program) 'cmsCode': cmsCode.trim().toUpperCase(),
      if (k == CatalogKind.session && i == null)
        'admissionYear': int.parse(admissionYear),
      if (k != CatalogKind.offering) 'name': name.trim(),
      'description': description.trim(),
      'code': k == CatalogKind.session && i == null
          ? season + admissionYear.substring(2)
          : code.trim(),
      'order': int.parse(order),
    };
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repository.write(
        i == null ? 'create' : 'edit',
        data,
        reason,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = catalogError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kind, i = widget.item;
    final adding = i == null;
    return AlertDialog(
      title: Text('${adding ? 'Add' : 'Edit'} ${k.label.toLowerCase()}'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!adding && i.parentName.isNotEmpty)
                  ListTile(
                    title: const Text('Parent record'),
                    subtitle: Text(i.parentName),
                  ),
                if (adding &&
                    [
                      CatalogKind.program,
                      CatalogKind.semester,
                      CatalogKind.offering,
                    ].contains(k))
                  CatalogPicker(
                    kind: CatalogKind.department,
                    selected: selection.department,
                    repository: widget.repository,
                    onChanged: (v) =>
                        setState(() => selection = selection.choose(v)),
                  ),
                if (adding &&
                    [CatalogKind.semester, CatalogKind.offering].contains(k))
                  CatalogPicker(
                    kind: CatalogKind.program,
                    parent: selection.department?.id,
                    enabled: selection.department != null,
                    selected: selection.program,
                    repository: widget.repository,
                    onChanged: (v) =>
                        setState(() => selection = selection.choose(v)),
                  ),
                if (adding && k == CatalogKind.offering) ...[
                  CatalogPicker(
                    kind: CatalogKind.semester,
                    parent: selection.program?.id,
                    enabled: selection.program != null,
                    selected: selection.semester,
                    repository: widget.repository,
                    onChanged: (v) =>
                        setState(() => selection = selection.choose(v)),
                  ),
                  CatalogPicker(
                    kind: CatalogKind.course,
                    selected: course,
                    repository: widget.repository,
                    onChanged: (v) => setState(() => course = v),
                  ),
                ],
                if (adding && k == CatalogKind.category)
                  DropdownButtonFormField<String>(
                    initialValue: domain,
                    decoration: const InputDecoration(
                      labelText: 'Category type',
                    ),
                    items: [
                      for (final d in categoryDomains)
                        DropdownMenuItem(value: d, child: Text(d)),
                    ],
                    onChanged: (v) => setState(() => domain = v!),
                  ),
                if (k != CatalogKind.offering)
                  field('Name', name, (v) => name = v, required: true),
                if (k != CatalogKind.session)
                  field('Code (optional)', code, (v) => code = v, max: 50),
                if (k == CatalogKind.program)
                  TextFormField(
                    initialValue: cmsCode,
                    decoration: const InputDecoration(
                      labelText: 'CMS program code',
                      helperText:
                          'Required to offer this program at registration.',
                    ),
                    validator: (v) =>
                        (v ?? '').isEmpty ||
                            RegExp(r'^[A-Za-z0-9]{1,50}$').hasMatch(v!)
                        ? null
                        : 'Use only letters and digits.',
                    onChanged: (v) => cmsCode = v,
                  ),
                if (k == CatalogKind.session && adding) ...[
                  DropdownButtonFormField<String>(
                    initialValue: season,
                    decoration: const InputDecoration(
                      labelText: 'Admission term',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'F', child: Text('Fall')),
                      DropdownMenuItem(value: 'S', child: Text('Spring')),
                    ],
                    onChanged: (v) => setState(() => season = v!),
                  ),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Admission year',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        RegExp(r'^[1-9][0-9]{3}$').hasMatch(v ?? '')
                        ? null
                        : 'Enter a four-digit admission year.',
                    onChanged: (v) => setState(() => admissionYear = v),
                  ),
                  if (admissionYear.length == 4)
                    Text('Session code · $season${admissionYear.substring(2)}'),
                ] else if (k == CatalogKind.session)
                  Text('Admission cohort · $code · $admissionYear'),
                if (adding && k == CatalogKind.semester)
                  field(
                    'Semester number',
                    number,
                    (v) => number = v,
                    required: true,
                    integer: true,
                  ),
                field(
                  'Description (optional)',
                  description,
                  (v) => description = v,
                  max: 500,
                ),
                field('Display order', order, (v) => order = v, integer: true),
                field(
                  'Reason for change',
                  reason,
                  (v) => reason = v,
                  required: true,
                  max: 500,
                ),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error!)),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(adding ? 'Save proposal' : 'Save changes'),
        ),
      ],
    );
  }
}

class CatalogImport extends StatefulWidget {
  const CatalogImport({super.key, required this.repository});
  final CatalogRepository repository;
  @override
  State<CatalogImport> createState() => _CatalogImportState();
}

class _CatalogImportState extends State<CatalogImport> {
  String input = '', reason = '', message = '';
  bool validated = false, busy = false;
  Future<void> submit(bool preview) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await widget.repository.rpc('campus_catalog_import', {
        'records': jsonDecode(input),
        'validate_only': preview,
        'reason': reason,
      });
      if (!mounted) return;
      if (!preview) {
        Navigator.pop(context, true);
        return;
      }
      setState(() {
        validated = true;
        message = '$result records validated. Staging creates proposals.';
      });
    } on FormatException {
      if (mounted) setState(() => message = 'Enter a valid JSON array.');
    } catch (e) {
      if (mounted) setState(() => message = catalogError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Import proposals'),
    content: SizedBox(
      width: 510,
      child: SingleChildScrollView(
        child: Column(
          children: [
            const Text(
              'Paste catalog records in parent-first order. Staged entries require separate activation.',
            ),
            TextField(
              enabled: !busy,
              decoration: const InputDecoration(labelText: 'JSON records'),
              maxLines: 5,
              onChanged: (v) => setState(() {
                input = v;
                validated = false;
              }),
            ),
            TextField(
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'Source or review reference',
              ),
              onChanged: (v) => setState(() {
                reason = v;
                validated = false;
              }),
            ),
            if (message.isNotEmpty) Text(message),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: busy ? null : () => submit(!validated),
        child: Text(validated ? 'Stage proposals' : 'Validate'),
      ),
    ],
  );
}

class AcademicReviews extends StatefulWidget {
  const AcademicReviews({super.key, required this.repository});
  final CatalogRepository repository;
  @override
  State<AcademicReviews> createState() => _AcademicReviewsState();
}

class _AcademicReviewsState extends State<AcademicReviews> {
  late Future<dynamic> rows;
  int offset = 0;
  String? error;
  void load() {
    rows = widget.repository.rpc('campus_academic_reviews', {
      'page_offset': offset,
    });
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> decide(dynamic r, bool accept) async {
    final reason = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => AccountFieldsDialog(
        title: accept ? 'Approve academic assignment?' : 'Decline correction?',
        fields: {'Review reference or reason': ''},
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await widget.repository.rpc('campus_academic_decide', {
        'request_id': r['id'],
        'approve': accept,
        'reason': reason.values.single,
      });
      if (mounted) setState(load);
    } catch (e) {
      if (mounted) setState(() => error = catalogError(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Academic assignment reviews')),
    body: FutureBuilder<dynamic>(
      future: rows,
      builder: (c, s) {
        if (s.hasError) {
          return TextButton(
            onPressed: () => setState(load),
            child: Text('${catalogError(s.error)} Retry'),
          );
        }
        if (!s.hasData) return const LinearProgressIndicator();
        return ListView(
          padding: const EdgeInsets.all(JournalTokens.sectionGap),
          children: [
            if (error != null) Text(error!),
            if (s.data.isEmpty) const Text('No pending academic corrections.'),
            for (final r in s.data)
              Card(
                child: ListTile(
                  title: Text(r['member'] ?? 'Campus member'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recorded: ${r['from']}'),
                      Text('Requested: ${r['to']}'),
                      Text(r['reason']),
                      Wrap(
                        children: [
                          TextButton(
                            onPressed: () => decide(r, false),
                            child: const Text('Decline'),
                          ),
                          FilledButton(
                            onPressed: () => decide(r, true),
                            child: const Text('Approve'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            Wrap(
              children: [
                if (offset > 0)
                  TextButton(
                    onPressed: () => setState(() {
                      offset -= 30;
                      load();
                    }),
                    child: const Text('Previous'),
                  ),
                if (s.data.length == 30)
                  TextButton(
                    onPressed: () => setState(() {
                      offset += 30;
                      load();
                    }),
                    child: const Text('Next'),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}
