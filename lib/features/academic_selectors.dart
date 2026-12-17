import 'package:flutter/material.dart';

import '../backend/academic_catalog.dart';
import '../backend/campus_backend.dart';
import '../design/journal_tokens.dart';

String catalogError(Object? error) => error is CampusException
    ? error.message
    : 'Catalog unavailable. Check the connection and retry.';

class AcademicSelectors extends StatelessWidget {
  const AcademicSelectors({
    super.key,
    required this.value,
    required this.onChanged,
    this.withSemester = true,
    this.withCourse = false,
    this.resourceLayout = false,
    this.leadingPicker,
    this.enabled = true,
    this.repository = const CatalogRepository(),
  });
  final AcademicSelection value;
  final ValueChanged<AcademicSelection> onChanged;
  final bool withSemester, withCourse, enabled, resourceLayout;
  final Widget? leadingPicker;
  final CatalogRepository repository;
  @override
  Widget build(BuildContext context) {
    final controls = <Widget>[
      ?leadingPicker,
      for (final (kind, selected, parent, ready) in [
        (CatalogKind.department, value.department, null, true),
        (
          CatalogKind.program,
          value.program,
          value.department?.id,
          value.department != null,
        ),
        if (withSemester)
          (
            CatalogKind.semester,
            value.semester,
            value.program?.id,
            value.program != null,
          ),
        if (withCourse)
          (
            CatalogKind.offering,
            value.offering,
            value.semester?.id,
            value.semester != null,
          ),
      ])
        CatalogPicker(
          key: ValueKey(kind.label),
          label: resourceLayout && kind == CatalogKind.offering
              ? 'Subject / Course'
              : null,
          kind: kind,
          selected: selected,
          parent: parent,
          enabled: enabled && ready,
          repository: repository,
          onChanged: (item) => onChanged(value.choose(item)),
        ),
    ];
    if (!resourceLayout) return Column(children: controls);
    return LayoutBuilder(
      builder: (context, bounds) {
        final minWidth = 245 * MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = ((bounds.maxWidth + 16) / (minWidth + 16))
            .floor()
            .clamp(1, 3);
        final width = (bounds.maxWidth - (columns - 1) * 16) / columns;
        return Wrap(
          spacing: 16,
          children: [
            for (final control in controls)
              SizedBox(width: width, child: control),
          ],
        );
      },
    );
  }
}

class CatalogPicker extends StatelessWidget {
  const CatalogPicker({
    super.key,
    required this.kind,
    required this.selected,
    this.label,
    this.menuBuilder,
    required this.onChanged,
    this.parent,
    this.domain = '',
    this.enabled = true,
    this.allowHistorical = false,
    this.repository = const CatalogRepository(),
  });
  final CatalogKind kind;
  final CatalogItem? selected;
  final String? label;
  final WidgetBuilder? menuBuilder;
  final CatalogId? parent;
  final ValueChanged<CatalogItem> onChanged;
  final String domain;
  final bool enabled, allowHistorical;
  final CatalogRepository repository;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: JournalTokens.inset),
    child: FormField<CatalogItem>(
      key: ValueKey((kind, parent, selected?.id)),
      initialValue: selected,
      validator: (_) => selected == null
          ? 'Select a ${kind.label.toLowerCase()}.'
          : !selected!.available && !allowHistorical
          ? 'Choose an active ${kind.label.toLowerCase()}.'
          : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label ?? kind.label,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          OutlinedButton(
            onPressed: !enabled
                ? null
                : () async {
                    final result = await showDialog<CatalogItem>(
                      context: context,
                      builder:
                          menuBuilder ??
                          (_) => CatalogSearch(
                            kind: kind,
                            parent: parent,
                            domain: domain,
                            repository: repository,
                          ),
                    );
                    if (result != null && context.mounted && field.mounted) {
                      field.didChange(result);
                      onChanged(result);
                    }
                  },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selected == null
                        ? 'Select ${(label ?? kind.label).toLowerCase()}'
                        : selected!.name +
                              (selected!.available ? '' : ' (inactive)'),
                    textAlign: TextAlign.start,
                  ),
                ),
                const Icon(Icons.expand_more),
              ],
            ),
          ),
          if (field.errorText != null)
            Text(
              field.errorText!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
  );
}

class CatalogSearch extends StatefulWidget {
  const CatalogSearch({
    super.key,
    required this.kind,
    this.parent,
    this.domain = '',
    required this.repository,
  });
  final CatalogKind kind;
  final CatalogId? parent;
  final String domain;
  final CatalogRepository repository;
  @override
  State<CatalogSearch> createState() => _CatalogSearchState();
}

class _CatalogSearchState extends State<CatalogSearch> {
  String query = '';
  int offset = 0;
  late Future<CatalogPage> page;
  void load() {
    page = widget.repository.list(
      widget.kind,
      parent: widget.parent,
      domain: widget.domain,
      search: query,
      offset: offset,
    ).timeout(const Duration(seconds:8));
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Select ${widget.kind.label.toLowerCase()}'),
    content: SizedBox(
      width: 440,
      height: 350,
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search options',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() {
              query = v;
              offset = 0;
              load();
            }),
          ),
          Expanded(
            child: FutureBuilder<CatalogPage>(
              future: page,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(catalogError(s.error)),
                        TextButton(
                          onPressed: () => setState(load),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                final result = s.requireData;
                return ListView(
                  children: [
                    if (result.items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          query.isEmpty
                              ? 'No available options in this catalog.'
                              : 'No matching options.',
                        ),
                      ),
                    for (final item in result.items)
                      ListTile(
                        title: Text(item.name),
                        subtitle: item.cmsCode.isNotEmpty
                            ? Text(item.cmsCode)
                            : item.code.isEmpty
                            ? null
                            : Text(item.code),
                        onTap: () => Navigator.pop(c, item),
                      ),
                    if (offset > 0 || result.more)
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
                          if (result.more)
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
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
    ],
  );
}
