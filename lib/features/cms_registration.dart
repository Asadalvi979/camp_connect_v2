import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../backend/academic_catalog.dart';
import '../design/journal_tokens.dart';
import 'academic_selectors.dart';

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
class CmsRegistration extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final catalog = repository ?? RegistrationCatalog(historical: historical);
    Widget pick(
      CatalogKind kind,
      CatalogItem? selected, {
      CatalogId? parent,
      bool ready = true,
    }) => CatalogPicker(
      key: ValueKey(kind.label),
      kind: kind,
      selected: selected,
      parent: parent,
      repository: catalog,
      allowHistorical: historical,
      enabled: enabled && ready,
      onChanged: (v) {
        if (kind == CatalogKind.session) {
          onSession(v);
        } else {
          onSelection(selection.choose(v));
        }
      },
    );
    final program = pick(
      CatalogKind.program,
      selection.program,
      parent: selection.department?.id,
      ready: selection.department != null,
    );
    final cohort = pick(CatalogKind.session, session);
    final preview = generatedCms(session, selection.program, number.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pick(CatalogKind.department, selection.department),
        LayoutBuilder(
          builder: (context, box) {
            final sideBySide =
                box.maxWidth >= 500 &&
                MediaQuery.textScalerOf(context).scale(16) <= 21;
            final width = sideBySide
                ? (box.maxWidth - JournalTokens.inset) / 2
                : box.maxWidth;
            return Wrap(
              spacing: JournalTokens.inset,
              children: [
                SizedBox(width: width, child: program),
                SizedBox(width: width, child: cohort),
              ],
            );
          },
        ),
        TextFormField(
          key: const ValueKey('Registration number'),
          controller: number,
          enabled: enabled,
          keyboardType: TextInputType.number,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          inputFormatters: [
            TextInputFormatter.withFunction(
              (old, next) => RegExp(r'[^0-9]').hasMatch(next.text) ? old : next,
            ),
          ],
          decoration: const InputDecoration(
            labelText: 'Four-digit registration number',
            helperText: 'Keep any leading zeros.',
          ),
          validator: (v) => RegExp(r'^[0-9]{4}$').hasMatch(v ?? '')
              ? null
              : 'Enter exactly four digits (0–9).',
          onChanged: onNumber,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: JournalTokens.inset),
          child: Semantics(
            liveRegion: true,
            child: InputDecorator(
              key: const ValueKey('CMS ID'),
              decoration: const InputDecoration(labelText: 'Generated CMS ID'),
              child: Text(
                preview ??
                    'Select a cohort and program, then enter four digits.',
              ),
            ),
          ),
        ),
        if (student)
          pick(
            CatalogKind.semester,
            selection.semester,
            parent: selection.program?.id,
            ready: selection.program != null,
          ),
      ],
    );
  }
}
