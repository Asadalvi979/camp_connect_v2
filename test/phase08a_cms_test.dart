import 'package:camp_connect_v2/backend/academic_catalog.dart';
import 'package:camp_connect_v2/features/cms_registration.dart';
import 'package:flutter/material.dart';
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

        await choose('Select department', 'Computing');
        await choose('Select degree program', 'Software');
        await choose('Select admission session', 'Fall intake');
        final field = find.byKey(const ValueKey('Registration number'));
        await t.ensureVisible(field);
        expect(t.widget<TextFormField>(field).controller, number);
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
        expect(find.text('F24-BSSE-0044'), findsOneWidget);
        await choose('Select semester', 'Term four');
        expect(find.text('F24-BSSE-0044'), findsOneWidget);
        await choose('Fall intake', 'Spring intake');
        expect(find.text('S25-BSSE-0044'), findsOneWidget);
        await t.enterText(field, '00044');
        await t.pump();
        expect(find.text('Enter exactly four digits (0–9).'), findsOneWidget);
        await t.enterText(field, '00a44');
        await t.pump();
        expect(number.text, '00044');
        await t.enterText(field, '0044');
        await choose('Computing', 'Design');
        expect(selection.program, isNull);
        expect(session!.code, 'S25');
        expect(find.text('S25-BSSE-0044'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}
