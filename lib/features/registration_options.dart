import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/journal_tokens.dart';

import '../backend/academic_catalog.dart';
import 'academic_selectors.dart';

typedef RegistrationChoice = ({CatalogItem item, CatalogItem? department});

/// Cache only permitted catalog metadata for this registration form and role.
class RegistrationOptions {
  RegistrationOptions(this.repository);
  final CatalogRepository repository;
  final _requests = <(CatalogKind, CatalogId?), Future<List<CatalogItem>>>{};
  final departmentsById = <CatalogId, CatalogItem>{};
  static const deadline = RegistrationCatalog.deadline;

  Future<List<CatalogItem>> _rows(CatalogKind kind, [CatalogId? parent]) {
    final key = (kind, parent);
    return _requests.putIfAbsent(key, () async {
      try {
        final rows = <CatalogItem>[];
        var offset = 0;
        while (true) {
          final page = await repository
              .list(kind, parent: parent, offset: offset)
              .timeout(deadline);
          rows.addAll(page.items);
          if (!page.more) return rows;
          if (page.items.isEmpty) {
            throw StateError('Empty catalog page with continuation');
          }
          offset += page.items.length;
        }
      } catch (_) {
        _requests.remove(key);
        rethrow;
      }
    });
  }

  Future<List<RegistrationChoice>> load(
    CatalogKind kind,
    CatalogId? parent,
  ) async {
    if (kind != CatalogKind.program) {
      return [
        for (final row in await _rows(kind, parent))
          (item: row, department: null),
      ];
    }
    // The existing public projection requires an authorized department ID per
    // degree query. Preserve that boundary and derive the department from it.
    final departments = await _rows(CatalogKind.department);
    departmentsById.addEntries(departments.map((d) => MapEntry(d.id, d)));
    final choices = <RegistrationChoice>[];
    for (var i = 0; i < departments.length; i += 4) {
      final batch = departments.skip(i).take(4);
      final groups = await Future.wait(
        batch.map(
          (department) async => [
            for (final degree in await _rows(kind, department.id))
              if (degree.parent == department.id && degree.cmsCode.isNotEmpty)
                (item: degree, department: department),
          ],
        ),
      );
      for (final group in groups) {
        choices.addAll(group);
      }
    }
    return choices;
  }
}

/// Field-anchored catalog menu shared by registration and project categories. The overlay shares the trigger's layout coordinates
/// and TapRegion, so the surrounding form remains interactive.
class RegistrationCatalogField extends StatefulWidget {
  const RegistrationCatalogField({
    super.key,
    required this.kind,
    required this.selected,
    required this.load,
    required this.onChanged,
    this.enabled = true,
    this.allowHistorical = false,
    this.label,
    this.requiredSelection = true,
    this.loadOnOpen = false,
  });
  final CatalogKind kind;
  final CatalogItem? selected;
  final Future<List<RegistrationChoice>> Function() load;
  final ValueChanged<CatalogItem> onChanged;
  final bool enabled, allowHistorical, requiredSelection, loadOnOpen;
  final String? label;

  @override
  State<RegistrationCatalogField> createState() =>
      _RegistrationCatalogFieldState();
}

class _RegistrationCatalogFieldState extends State<RegistrationCatalogField> {
  final overlay = OverlayPortalController();
  final trigger = FocusNode();
  final region = Object();
  Future<List<RegistrationChoice>>? pending;

  @override
  void initState() {
    super.initState();
    if (widget.enabled && !widget.loadOnOpen) load();
  }

  void load() {
    final request = widget.load().timeout(RegistrationOptions.deadline);
    pending = request;
    // Preload even when closed. FutureBuilder displays the original error on open.
    request.ignore();
  }

  void close({bool restore = true}) {
    if (!overlay.isShowing) return;
    overlay.hide();
    if (restore) trigger.requestFocus();
    setState(() {});
  }

  void open() {
    if (!widget.enabled || overlay.isShowing) return;
    if (pending == null || widget.loadOnOpen) load();
    overlay.show();
    setState(() {});
  }

  @override
  void dispose() {
    trigger.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label ?? widget.kind.label;
    final selected = widget.selected;
    return Padding(
      padding: const EdgeInsets.only(bottom: JournalTokens.inset),
      child: FormField<CatalogItem>(
        initialValue: selected,
        validator: (_) => selected == null
            ? (widget.requiredSelection
                  ? 'Select a ${widget.kind.label.toLowerCase()}.'
                  : null)
            : !selected.available && !widget.allowHistorical
            ? 'Choose an active ${label.toLowerCase()}.'
            : null,
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            OverlayPortal.overlayChildLayoutBuilder(
              controller: overlay,
              overlayChildBuilder: (context, info) {
                final anchor = MatrixUtils.transformRect(
                  info.childPaintTransform,
                  Offset.zero & info.childSize,
                );
                final media = MediaQuery.of(context);
                final top = media.viewPadding.top + 4;
                final bottom =
                    info.overlaySize.height -
                    math.max(
                      media.viewInsets.bottom,
                      media.viewPadding.bottom,
                    ) -
                    4;
                final below = bottom - anchor.bottom - 2;
                final above = anchor.top - top - 2;
                final flip = below < 96 && above > below;
                if (anchor.bottom < top || anchor.top > bottom) {
                  return const SizedBox.shrink();
                }
                final height = (flip ? above : below).clamp(0.0, 264.0);
                return Stack(
                  children: [
                    Positioned(
                      left: anchor.left,
                      width: anchor.width,
                      top: flip ? null : anchor.bottom + 2,
                      bottom: flip
                          ? info.overlaySize.height - anchor.top + 2
                          : null,
                      child: TapRegion(
                        groupId: region,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: height),
                          child: _RegistrationMenu(
                            kind: widget.kind,
                            options: pending!,
                            selected: selected,
                            historical: widget.allowHistorical,
                            retry: () => setState(load),
                            close: close,
                            select: (item) {
                              close();
                              field.didChange(item);
                              widget.onChanged(item);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              child: TapRegion(
                groupId: region,
                onTapOutside: (_) => close(restore: false),
                child: Focus(
                  canRequestFocus: false,
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.arrowDown) {
                      open();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: Semantics(
                    expanded: overlay.isShowing,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, JournalTokens.target),
                        visualDensity: VisualDensity.standard,
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      focusNode: trigger,
                      onPressed: !widget.enabled
                          ? null
                          : () => overlay.isShowing ? close() : open(),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              selected == null
                                  ? 'Select ${label.toLowerCase()}'
                                  : selected.name +
                                        (selected.available
                                            ? ''
                                            : ' (inactive)'),
                              textAlign: TextAlign.start,
                            ),
                          ),
                          Icon(
                            overlay.isShowing
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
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
}

class _RegistrationMenu extends StatefulWidget {
  const _RegistrationMenu({
    required this.kind,
    required this.options,
    required this.selected,
    required this.historical,
    required this.retry,
    required this.close,
    required this.select,
  });
  final CatalogKind kind;
  final Future<List<RegistrationChoice>> options;
  final CatalogItem? selected;
  final bool historical;
  final VoidCallback retry, close;
  final ValueChanged<CatalogItem> select;
  @override
  State<_RegistrationMenu> createState() => _RegistrationMenuState();
}

class _RegistrationMenuState extends State<_RegistrationMenu> {
  String query = '';
  CatalogId? department;
  bool filteringDepartments = false;
  final scroll = ScrollController();
  final scope = FocusScopeNode();

  @override
  void dispose() {
    scroll.dispose();
    scope.dispose();
    super.dispose();
  }

  void filterDepartment(CatalogId? value) => setState(() {
    department = value;
    filteringDepartments = false;
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: 'registration-${widget.kind.name}-menu',
      label: '${widget.kind.label} options',
      child: Material(
        elevation: 3,
        color: JournalTokens.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: JournalTokens.line),
          borderRadius: BorderRadius.circular(JournalTokens.controlRadius),
        ),
        child: FocusScope(
          node: scope,
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
              return KeyEventResult.ignored;
            }
            if (event.logicalKey == LogicalKeyboardKey.escape) {
              widget.close();
            } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
              node.nextFocus();
            } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
              node.previousFocus();
            } else {
              return KeyEventResult.ignored;
            }
            return KeyEventResult.handled;
          },
          child: Scrollbar(
            controller: scroll,
            child: SingleChildScrollView(
              controller: scroll,
              child: FutureBuilder<List<RegistrationChoice>>(
                future: widget.options,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator(
                        semanticsLabel: 'Loading options',
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(catalogError(snapshot.error)),
                          ),
                          TextButton(
                            onPressed: widget.retry,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  final rows = snapshot.requireData;
                  final departments = {
                    for (final r in rows)
                      if (r.department != null)
                        r.department!.id: r.department!.name,
                  };
                  final matches = rows
                      .where(
                        (r) =>
                            (department == null ||
                                department == r.department?.id) &&
                            [
                                  r.item.name,
                                  r.item.code,
                                  r.item.cmsCode,
                                  r.department?.name ?? '',
                                ]
                                .join(' ')
                                .toLowerCase()
                                .contains(query.toLowerCase().trim()),
                      )
                      .toList();
                  final hasSelection = matches.any(
                    (r) => r.item.id == widget.selected?.id,
                  );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (filteringDepartments) ...[
                        ListTile(
                          title: const Text('All departments'),
                          onTap: () => filterDepartment(null),
                        ),
                        for (final d in departments.entries)
                          ListTile(
                            title: Text(d.value),
                            onTap: () => filterDepartment(d.key),
                          ),
                      ] else ...[
                        if (departments.length > 1)
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => filteringDepartments = true),
                            icon: const Icon(Icons.filter_list, size: 18),
                            label: Text(
                              departments[department] ?? 'Filter by department',
                            ),
                          ),
                        if (rows.length > 8)
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: TextField(
                              decoration: const InputDecoration(
                                labelText: 'Search options',
                                prefixIcon: Icon(Icons.search),
                              ),
                              onChanged: (v) => setState(() => query = v),
                            ),
                          ),
                        if (matches.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              rows.isEmpty
                                  ? 'No available options in this catalog.'
                                  : 'No matching options.',
                            ),
                          ),
                        for (final r in matches)
                          Semantics(
                            selected: r.item.id == widget.selected?.id,
                            child: ListTile(
                              minTileHeight: JournalTokens.target,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 2,
                              ),
                              selected: r.item.id == widget.selected?.id,
                              selectedTileColor: JournalTokens.tint,
                              focusColor: JournalTokens.highlight,
                              autofocus: hasSelection
                                  ? r.item.id == widget.selected?.id
                                  : r == matches.first,
                              enabled: r.item.available || widget.historical,
                              title: Text(
                                r.item.name +
                                    (r.item.available ? '' : ' (inactive)'),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              subtitle: widget.kind == CatalogKind.program
                                  ? Text(r.item.cmsCode)
                                  : null,
                              trailing: r.item.id == widget.selected?.id
                                  ? const Icon(Icons.check, size: 18)
                                  : null,
                              onTap: () => widget.select(r.item),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
