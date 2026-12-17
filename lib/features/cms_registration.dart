import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../backend/academic_catalog.dart';
import '../design/journal_tokens.dart';
import 'registration_options.dart';

String? generatedCms(
  CatalogItem? session,
  CatalogItem? program,
  String number,
) {
  if (!RegExp(r'^[FS][0-9]{2}$').hasMatch(session?.code ?? '') ||
      !RegExp(r'^[A-Z0-9]+$').hasMatch(program?.cmsCode ?? '') ||
      !RegExp(r'^[0-9]{4}$').hasMatch(number)) {
    return null;
  }
  return '${session!.code}-${program!.cmsCode}-$number';
}

/// Both roles pick the degree once. The admission cohort is independent of term.
class CmsRegistration extends StatefulWidget {
  const CmsRegistration({
    super.key,
    required this.selection,
    required this.session,
    required this.number,
    required this.onSelection,
    required this.onSession,
    required this.onNumber,
    required this.student,
    required this.historical,
    required this.enabled,
    this.repository,
  });
  final AcademicSelection selection;
  final CatalogItem? session;
  final TextEditingController number;
  final ValueChanged<AcademicSelection> onSelection;
  final ValueChanged<CatalogItem> onSession;
  final ValueChanged<String> onNumber;
  final bool student, historical, enabled;
  final CatalogRepository? repository;
  @override
  State<CmsRegistration> createState() => _CmsRegistrationState();
}

class _CmsRegistrationState extends State<CmsRegistration> {
  late RegistrationOptions catalog;
  final numberFocus = FocusNode();
  bool numberFocused = false;
  @override
  void dispose() {
    numberFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    resetCatalog();
  }

  void resetCatalog() {
    catalog = RegistrationOptions(
      widget.repository ?? RegistrationCatalog(historical: widget.historical),
    );
  }

  @override
  void didUpdateWidget(CmsRegistration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository ||
        oldWidget.historical != widget.historical ||
        oldWidget.student != widget.student) {
      resetCatalog();
    }
  }

  Widget pick(CatalogKind kind, CatalogItem? selected, {CatalogId? parent}) {
    final scope = catalog;
    return RegistrationCatalogField(
      key: ValueKey((scope, kind, parent)),
      kind: kind,
      selected: selected,
      allowHistorical: widget.historical,
      enabled:
          widget.enabled && (kind != CatalogKind.semester || parent != null),
      load: () => scope.load(kind, parent),
      onChanged: (item) {
        if (!mounted || scope != catalog) return;
        if (kind == CatalogKind.session) {
          widget.onSession(item);
        } else if (kind == CatalogKind.program) {
          if (item.id == widget.selection.program?.id) return;
          final department = scope.departmentsById[item.parent];
          if (department != null) {
            widget.onSelection(
              widget.selection.choose(department).choose(item),
            );
          }
        } else {
          widget.onSelection(widget.selection.choose(item));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.selection;
    final prefix = [
      widget.session?.code ?? 'Session',
      selection.program?.cmsCode ?? 'Program',
      '',
    ].join('-');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final paired =
                box.maxWidth >= 480 &&
                MediaQuery.textScalerOf(context).scale(16) <= 21;
            final width = paired
                ? (box.maxWidth - JournalTokens.inset) / 2
                : box.maxWidth;
            return Wrap(
              spacing: JournalTokens.inset,
              children: [
                SizedBox(
                  width: width,
                  child: pick(CatalogKind.session, widget.session),
                ),
                SizedBox(
                  width: width,
                  child: pick(CatalogKind.program, selection.program),
                ),
              ],
            );
          },
        ),
        if (selection.department != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('Department · ${selection.department!.name}'),
          ),
        FormField<String>(
          key: const ValueKey('CMS ID'),
          initialValue: widget.number.text,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (_) => RegExp(r'^[0-9]{4}$').hasMatch(widget.number.text)
              ? null
              : 'Enter exactly four digits (0–9).',
          builder: (field) => Focus(
            canRequestFocus: false,
            onFocusChange: (v) => setState(() => numberFocused = v),
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.translucent,
              onTap: widget.enabled ? numberFocus.requestFocus : null,
              child: InputDecorator(
                isFocused: numberFocused,
                decoration: InputDecoration(
                  labelText: 'CMS ID',
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  enabled: widget.enabled,
                  errorText: field.errorText,
                  helperText:
                      'Enter the final four digits, including leading zeros.',
                  helperMaxLines: 3,
                  errorMaxLines: 2,
                ),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final style = Theme.of(context).textTheme.bodyLarge!;
                    final scaler = MediaQuery.textScalerOf(context);
                    final measure = TextPainter(
                      text: TextSpan(text: prefix, style: style),
                      textDirection: Directionality.of(context),
                      textScaler: scaler,
                    )..layout();
                    final stacked =
                        measure.width + scaler.scale(78) > bounds.maxWidth;
                    measure.dispose();
                    final fixed = Semantics(
                      label: 'Read-only CMS prefix: $prefix',
                      excludeSemantics: true,
                      child: Text(prefix, style: style),
                    );
                    final input = Semantics(
                      label: 'CMS ID, four-digit registration number',
                      child: TextField(
                        key: const ValueKey('Registration number'),
                        focusNode: numberFocus,
                        controller: widget.number,
                        enabled: widget.enabled,
                        style: style,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          hintText: '0000',
                          isCollapsed: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                        ),
                        inputFormatters: [
                          TextInputFormatter.withFunction(
                            (old, next) =>
                                RegExp(r'^[0-9]{0,4}$').hasMatch(next.text)
                                ? next
                                : old,
                          ),
                        ],
                        onChanged: (v) {
                          field.didChange(v);
                          widget.onNumber(v);
                        },
                      ),
                    );
                    return Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        fixed,
                        SizedBox(
                          width: stacked ? bounds.maxWidth : scaler.scale(76),
                          child: input,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        if (widget.student) ...[
          const SizedBox(height: JournalTokens.inset),
          pick(
            CatalogKind.semester,
            selection.semester,
            parent: selection.program?.id,
          ),
        ],
      ],
    );
  }
}
