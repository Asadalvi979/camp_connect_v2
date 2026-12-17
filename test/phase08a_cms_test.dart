import 'dart:async';

import 'package:camp_connect_v2/features/registration_options.dart';
import 'package:camp_connect_v2/backend/academic_catalog.dart';
import 'package:camp_connect_v2/features/cms_registration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogItem record(
  CatalogKind kind,
  String id, {
  String code = '',
  String cms = '',
  String? parent,
}) => CatalogItem.fromJson({
  'id': id,
  'name': id,
  'kind': kind.name,
  'code': code,
  'cmsCode': cms,
  'parentId': parent,
});

class TestCatalog extends CatalogRepository {
  final rows = [
    record(CatalogKind.department, 'Computing'),
    record(CatalogKind.department, 'Design'),
    record(CatalogKind.program, 'Software', cms: 'BSSE', parent: 'Computing'),
    record(CatalogKind.program, 'Design systems', cms: 'BDS', parent: 'Design'),
    record(CatalogKind.session, 'Fall intake', code: 'F24'),
    record(CatalogKind.session, 'Spring intake', code: 'S25'),
    record(CatalogKind.semester, 'Term four', parent: 'Software'),
  ];
  @override
  Future<CatalogPage> list(
    CatalogKind kind, {
    CatalogId? parent,
    String domain = '',
    String search = '',
    bool manage = false,
    String state = 'all',
    int offset = 0,
  }) async => (
    items: rows
        .where((r) => r.kind == kind && (parent == null || parent == r.parent))
        .toList(),
    more: false,
  );
}

void main() {
  test('CMS preview requires a canonical session, explicitly coded degree and exactly four ASCII digits', () {
    final p = record(CatalogKind.program, 'Software', cms: 'BSSE');
    for (final code in ['F24', 'S25']) {
      final session = record(CatalogKind.session, 'Admission', code: code);
      expect(generatedCms(session, p, '0044'), '$code-BSSE-0044');
      for (final number in ['004', '00044', '+044', '٠٠٤٤', '4.44', '004a']) {
        expect(generatedCms(session, p, number), isNull);
      }
      expect(
        generatedCms(
          session,
          record(CatalogKind.program, 'BSSE', code: 'BSSE'),
          '0000',
        ),
        isNull,
      );
    }
    for (final code in ['A24', 'F2024', 'F2']) {
      expect(
        generatedCms(
          record(CatalogKind.session, 'Admission', code: code),
          p,
          '0044',
        ),
        isNull,
      );
    }
  });
  testWidgets(
    'Timed out menu can retry and ignore a late completion after dismissal',
    (tester) async {
      final pending = Completer<List<RegistrationChoice>>();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RegistrationCatalogField(
              kind: CatalogKind.session,
              selected: null,
              onChanged: (_) {},
              load: () => ++calls == 1 ? pending.future : Future.value([]),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select admission session'));
      await tester.pump();
      await tester.pump(RegistrationOptions.deadline);
      await tester.pumpAndSettle();
      expect(find.textContaining('Catalog unavailable'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text('No available options in this catalog.'),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      pending.complete([]);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'A larger permitted catalog can be searched without another request',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RegistrationCatalogField(
              selected: null,
              onChanged: (_) {},
              kind: CatalogKind.session,
              load: () async {
                calls++;
                return [
                  for (var n = 0; n < 12; n++)
                    (
                      item: record(CatalogKind.session, 'Session $n'),
                      department: null,
                    ),
                ];
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select admission session'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'absent');
      await tester.pump();
      expect(find.text('No matching options.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Session 11');
      await tester.pump();
      expect(find.widgetWithText(ListTile, 'Session 11'), findsOneWidget);
      expect(calls, 1);
    },
  );
  testWidgets(
    'Anchored menu geometry, selected semantics, arrow keys and focus restoration',
    (t) async {
      final rows = TestCatalog().rows
          .where((r) => r.kind == CatalogKind.session)
          .toList();
      var selected = rows.first;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: StatefulBuilder(
                  builder: (context, update) => RegistrationCatalogField(
                    kind: CatalogKind.session,
                    selected: selected,
                    load: () async => [
                      for (final r in rows) (item: r, department: null),
                    ],
                    onChanged: (value) => update(() => selected = value),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final button = find.byType(OutlinedButton);
      final rect = t.getRect(button);
      final routeBarriers = find
          .byType(ModalBarrier)
          .evaluate()
          .map((e) => e.widget)
          .toList();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.byType(ModalBarrier).evaluate().map((e) => e.widget),
        orderedEquals(routeBarriers),
      );
      final option = find.widgetWithText(ListTile, 'Fall intake');
      final item = t.getRect(option);
      expect(item.left, closeTo(rect.left, 1));
      expect(item.top, closeTo(rect.bottom + 2, 1));
      expect(item.width, closeTo(rect.width, 1));
      expect(t.getSemantics(option).flagsCollection.isSelected.name, 'isTrue');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(selected.name, 'Spring intake');
      expect(find.byType(ListTile), findsNothing);
      expect(t.widget<OutlinedButton>(button).focusNode!.hasFocus, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(2));
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(ListTile), findsNothing);
      expect(t.widget<OutlinedButton>(button).focusNode!.hasFocus, isTrue);
    },
  );
  testWidgets(
    'Open menu follows scroll, yields to the next field, and fits above a software keyboard',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 800);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetViewInsets);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final catalog = TestCatalog();
      Widget picker(CatalogKind kind) => RegistrationCatalogField(
        kind: kind,
        selected: null,
        onChanged: (_) {},
        load: () async => [
          for (final row in catalog.rows.where((r) => r.kind == kind))
            (item: row, department: null),
        ],
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  const SizedBox(height: 240),
                  picker(CatalogKind.session),
                  picker(CatalogKind.semester),
                  const SizedBox(height: 700),
                ],
              ),
            ),
          ),
        ),
      );
      final second = find.widgetWithText(OutlinedButton, 'Select semester');
      await t.tap(second);
      await t.pumpAndSettle();
      final item = find.widgetWithText(ListTile, 'Term four');
      expect(t.getRect(item).top, closeTo(t.getRect(second).bottom + 2, 1));
      scroll.jumpTo(55);
      await t.pumpAndSettle();
      expect(t.getRect(item).top, closeTo(t.getRect(second).bottom + 2, 1));
      t.view.viewInsets = const FakeViewPadding(bottom: 455);
      await t.pumpAndSettle();
      expect(t.getRect(item).bottom, closeTo(t.getRect(second).top - 2, 1));
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      await t.tap(find.text('Select admission session'));
      await t.pumpAndSettle();
      expect(item, findsNothing);
      expect(find.widgetWithText(ListTile, 'Fall intake'), findsOneWidget);
    },
  );
  testWidgets(
    'Registration keeps a pending degree selection across the responsive breakpoint',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1000, 900);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final repo = TestCatalog(), number = TextEditingController();
      addTearDown(number.dispose);
      var value = AcademicSelection(department: repo.rows.first);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (c, update) => CmsRegistration(
                  selection: value,
                  session: null,
                  number: number,
                  onSelection: (v) => update(() => value = v),
                  onSession: (_) {},
                  onNumber: (_) {},
                  student: true,
                  historical: false,
                  enabled: true,
                  repository: repo,
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Select degree program'));
      await t.pumpAndSettle();
      t.view.physicalSize = const Size(390, 844);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ListTile, 'Software'));
      await t.pumpAndSettle();
      expect(value.program?.cmsCode, 'BSSE');
      expect(find.widgetWithText(OutlinedButton, 'Software'), findsOneWidget);
    },
  );
  for (final (width, scale) in [(320.0, 2.0), (1200.0, 1.0)]) {
    testWidgets(
      'CMS builder updates safely at width $width and text scale $scale',
      (t) async {
        t.view.physicalSize = Size(width, 1100);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final number = TextEditingController();
        addTearDown(number.dispose);
        var selection = const AcademicSelection();
        CatalogItem? session;
        final repo = TestCatalog();
        await t.pumpWidget(
          MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (c, update) => Form(
                    child: CmsRegistration(
                      selection: selection,
                      session: session,
                      number: number,
                      onSelection: (v) => update(() => selection = v),
                      onSession: (v) => update(() => session = v),
                      onNumber: (_) => update(() {}),
                      repository: repo,
                      student: true,
                      historical: false,
                      enabled: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        Future<void> choose(String label, String name) async {
          final button = find.widgetWithText(OutlinedButton, label);
          await t.ensureVisible(button);
          await t.tap(button);
          await t.pumpAndSettle();
          final option = find.widgetWithText(ListTile, name);
          await t.ensureVisible(option);
          await t.pumpAndSettle();
          await t.tap(option);
          await t.pumpAndSettle();
        }

        await choose('Select degree program', 'Software');
        await choose('Select admission session', 'Fall intake');
        final field = find.byKey(const ValueKey('Registration number'));
        await t.ensureVisible(field);
        expect(t.widget<TextField>(field).controller, number);
        expect(
          t
              .widget<EditableText>(
                find.descendant(of: field, matching: find.byType(EditableText)),
              )
              .keyboardType,
          TextInputType.number,
        );
        await t.enterText(field, '0044');
        await t.pump();
        expect(find.text('F24-BSSE-'), findsOneWidget);
        expect(number.text, '0044');
        await choose('Select semester', 'Term four');
        expect(find.text('F24-BSSE-'), findsOneWidget);
        expect(number.text, '0044');
        await choose('Fall intake', 'Spring intake');
        expect(find.text('S25-BSSE-'), findsOneWidget);
        expect(number.text, '0044');
        expect(find.text('Generated CMS ID'), findsNothing);
        await t.enterText(field, '00044');
        await t.pump();
        expect(number.text, '0044');
        await t.enterText(field, '00a44');
        await t.pump();
        expect(number.text, '0044');
        await t.enterText(field, '044');
        await t.pump();
        expect(find.text('Enter exactly four digits (0–9).'), findsOneWidget);
        await t.enterText(field, '0044');
        await choose('Software', 'Design systems');
        expect(selection.department!.name, 'Design');
        expect(selection.semester, isNull);
        expect(find.text('S25-BDS-'), findsOneWidget);
        expect(number.text, '0044');
        expect(session!.code, 'S25');
        expect(find.text('S25-BSSE-0044'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}
