import 'package:camp_connect_v2/backend/academic_catalog.dart';
import 'package:camp_connect_v2/backend/campus_backend.dart';
import 'package:camp_connect_v2/design/campus_shell.dart';
import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/features/academic_management.dart';
import 'package:camp_connect_v2/features/academic_correction.dart';
import 'package:camp_connect_v2/features/academic_selectors.dart';
import 'package:camp_connect_v2/features/account_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogItem row(
  CatalogKind kind,
  String name, {
  String? parent,
  bool available = true,
}) => CatalogItem.fromJson({
  'kind': kind.name,
  'name': name,
  'id': name,
  'parentId': parent,
  'available': available,
});

class FixtureCatalog extends CatalogRepository {
  final records = <CatalogItem>[
    row(CatalogKind.department, 'First department'),
    row(CatalogKind.department, 'Second department'),
    row(CatalogKind.program, 'Degree X', parent: 'First department'),
    row(CatalogKind.semester, 'Term ten', parent: 'Degree X'),
    row(CatalogKind.offering, 'Shared subject', parent: 'Term ten'),
  ];
  bool error = false;
  bool denied = false;
  final writes = <String>[];
  Map<String, dynamic>? lastRequest;
  @override
  Future<dynamic> rpc(String method, Map<String, dynamic> params) async {
    if (method != 'campus_academic_request') throw StateError('Unexpected RPC');
    lastRequest = params;
    return 'test-request';
  }

  @override
  Future<CatalogPage> list(
    CatalogKind kind, {
    CatalogId? parent,
    String domain = '',
    String search = '',
    bool manage = false,
    String state = 'all',
    int offset = 0,
  }) async {
    if (denied) {
      throw const CampusException(
        '42501',
        'You do not have permission to perform this action.',
      );
    }
    if (error) throw const CampusException('offline', 'Catalog unavailable');
    return (
      items: records
          .where(
            (v) =>
                v.kind == kind &&
                (parent == null || v.parent == parent) &&
                v.name.contains(search),
          )
          .toList(),
      more: false,
    );
  }

  @override
  Future<void> write(
    String command,
    Map<String, dynamic> item,
    String reason,
  ) async {
    writes.add('$command ${item['name']} $reason');
  }
}

void main() {
  testWidgets(
    'F01 dependent selections filter by parent, preserve repeated selections and clear incompatible descendants',
    (t) async {
      final repo = FixtureCatalog();
      var value = const AcademicSelection();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (c, update) => AcademicSelectors(
                repository: repo,
                withCourse: true,
                value: value,
                onChanged: (v) => update(() => value = v),
              ),
            ),
          ),
        ),
      );
      Future<void> choose(String label, String item) async {
        await t.tap(find.widgetWithText(OutlinedButton, label));
        await t.pumpAndSettle();
        await t.tap(find.widgetWithText(ListTile, item));
        await t.pumpAndSettle();
      }

      await choose('Select department', 'First department');
      await choose('Select degree program', 'Degree X');
      await choose('Select semester', 'Term ten');
      await choose('Select course offering', 'Shared subject');
      await choose('First department', 'First department');
      expect(value.offering!.name, 'Shared subject');
      await choose('First department', 'Second department');
      expect(value.ids, {
        'departmentId': 'Second department',
        'programId': null,
      });
      expect(value.offering, isNull);
      await t.tap(find.widgetWithText(OutlinedButton, 'Select degree program'));
      await t.pumpAndSettle();
      expect(
        find.text('No available options in this catalog.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Picker retains historic inactive names and offers retry, filtering and keyboard focus at double text scale',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final repo = FixtureCatalog()..error = true;
      final name = List.filled(8, 'Recorded name').join(' ');
      await t.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: CatalogPicker(
              kind: CatalogKind.department,
              selected: row(CatalogKind.department, name, available: false),
              onChanged: (_) {},
              repository: repo,
            ),
          ),
        ),
      );
      expect(find.text('$name (inactive)'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text('Catalog unavailable'), findsOneWidget);
      repo.error = false;
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'no match');
      await t.pumpAndSettle();
      expect(find.text('No matching options.'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'A08 validates and saves catalog proposals and edits on narrow and wide layouts',
    (t) async {
      final repo = FixtureCatalog();
      for (final width in [390.0, 1440.0]) {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 960);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AcademicManagement(repository: repo),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final create = width == 390;
        await t.tap(
          create ? find.text('Add department') : find.text('Edit').first,
        );
        await t.pumpAndSettle();
        final save = find.text(create ? 'Save proposal' : 'Save changes');
        await t.tap(save);
        await t.pump();
        expect(find.text('This field is required.'), findsWidgets);
        await t.enterText(
          find.widgetWithText(TextFormField, 'Name'),
          'Test display',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'Reason for change'),
          'local review',
        );
        await t.tap(save);
        await t.pumpAndSettle();
        expect(
          repo.writes.last,
          '${create ? 'create' : 'edit'} Test display local review',
        );
        expect(t.takeException(), isNull);
      }
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
    },
  );

  testWidgets(
    'S06 correction submits stable IDs and the recorded identity revision',
    (t) async {
      final repo = FixtureCatalog();
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => AcademicCorrection(
                    repository: repo,
                    account: {
                      'category': 'Student',
                      'statusVersion': 7,
                      'academicSelection': [
                        for (final item in repo.records.where(
                          (item) => [
                            'First department',
                            'Degree X',
                            'Term ten',
                          ].contains(item.name),
                        ))
                          {
                            'id': item.id.value,
                            'kind': item.kind.name,
                            'name': item.name,
                            'parentId': item.parent?.value,
                            'available': true,
                          },
                      ],
                    },
                  ),
                ),
                child: const Text('Request correction'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Request correction'));
      await t.pumpAndSettle();
      expect(find.widgetWithText(OutlinedButton, 'Term ten'), findsOneWidget);
      await t.tap(find.text('Request review'));
      await t.pump();
      expect(find.text('A reason is required.'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Local registrar review');
      await t.tap(find.text('Request review'));
      await t.pumpAndSettle();
      expect(repo.lastRequest!['expected'], 7);
      expect(repo.lastRequest!['selection'], {
        'departmentId': 'First department',
        'programId': 'Degree X',
        'semesterId': 'Term ten',
      });
    },
  );
  testWidgets('S02 provisional policy documents are bundled and versioned', (
    t,
  ) async {
    for (final entry in {
      'terms': 'dev-terms-1',
      'guidelines': 'dev-guidelines-1',
    }.entries) {
      final text = await rootBundle.loadString(
        'assets/policies/development_${entry.key}.txt',
      );
      expect(text, contains(entry.value));
      expect(text, contains('has not approved'));
    }
  });
  testWidgets('A08 removes management controls when the server denies access', (
    t,
  ) async {
    final repo = FixtureCatalog()..denied = true;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AcademicManagement(repository: repo)),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.text('You do not have permission to perform this action.'),
      findsOneWidget,
    );
    expect(find.text('Import records'), findsNothing);
    expect(find.text('Add department'), findsNothing);
    repo.denied = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('Add department'), findsOneWidget);
  });
  testWidgets(
    'Profiles group private projections, contextual actions, Alumni work and own empty states',
    (t) async {
      for (final own in [true, false]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ProfileSummary(
                  profile: {
                    'name': 'Test member',
                    'category': own ? 'Student' : 'Alumni',
                    'department': 'Recorded department',
                    if (!own) 'company': 'Synthetic studio',
                  },
                  onEdit: own ? () {} : null,
                  onSettings: own ? () {} : null,
                ),
              ),
            ),
          ),
        );
        expect(find.text('Edit profile'), own ? findsOneWidget : findsNothing);
        expect(find.text('Add information'), own ? findsWidgets : findsNothing);
        expect(
          find.text('Professional links'),
          own ? findsOneWidget : findsNothing,
        );
        if (!own) expect(find.text('Synthetic studio'), findsOneWidget);
      }
    },
  );
  testWidgets(
    'Desktop Announcements fits on one line and retains a 48-pixel target',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1440, 960);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final font = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
      await font.load();
      for (final admin in [false, true]) {
        final name = admin ? 'Academic management' : 'Announcements';
        await t.pumpWidget(
          MaterialApp(
            theme: campusTheme(),
            home: CampusShell(
              admin: admin,
              title: 'Home',
              onLogout: () {},
              destinations: [CampusDestination(name, Icons.campaign, () {})],
              child: const SizedBox(),
            ),
          ),
        );
        final label = find.text(name);
        expect(t.renderObject<RenderParagraph>(label).didExceedMaxLines, false);
        expect(
          t.getSize(find.widgetWithText(ListTile, name)).height,
          greaterThanOrEqualTo(48),
        );
      }
    },
  );
}
