import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/features/project_fields.dart';
import 'package:camp_connect_v2/features/project_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'F04 and F09 ordered terms edit, validate and restore the draft representation',
    (t) async {
      final stored = TextEditingController(text: 'Design, Flutter');
      addTearDown(stored.dispose);
      final form = GlobalKey<FormState>();
      await t.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: Form(
              key: form,
              child: ProjectTermsField(
                label: 'Required skills',
                value: stored,
                enabled: true,
              ),
            ),
          ),
        ),
      );
      final entry = find.byType(TextFormField);
      expect(find.byType(InputChip), findsNWidgets(2));
      await t.tap(find.text('Design'));
      await t.enterText(entry, 'Research');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(stored.text, 'Research, Flutter');
      await t.enterText(entry, 'flutter');
      expect(form.currentState!.validate(), isFalse);
      await t.pump();
      expect(find.text('Each value must be different.'), findsOneWidget);
      await t.enterText(entry, 'QA');
      await t.tap(find.byTooltip('Add to required skills'));
      await t.pump();
      expect(stored.text, 'Research, Flutter, QA');
      final chip = t.widget<InputChip>(
        find.widgetWithText(InputChip, 'Flutter'),
      );
      chip.onDeleted!();
      await t.pump();
      expect(stored.text, 'Research, QA');
      await t.enterText(entry, 'x' * 300);
      expect(form.currentState!.validate(), isFalse);
    },
  );
  testWidgets('Optional directory difficulty can be selected and cleared', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: campusTheme(),
        home: Scaffold(
          body: ListView(
            key: const PageStorageKey('workspace-Explore'),
            children: [
              ExpansionTile(
                title: const Text('Filters'),
                children: [
                  StatefulBuilder(
                    builder: (context, update) => ProjectChoiceField(
                      label: 'Difficulty',
                      items: projectDifficulties,
                      value: selected,
                      optional: true,
                      onChanged: (value) => update(() => selected = value),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Any'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Intermediate'));
    await tester.pumpAndSettle();
    expect(selected, 'Intermediate');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Intermediate'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Any'));
    await tester.pumpAndSettle();
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('A maximum-length directory title wraps at double text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final title = ('Accessible campus routes for new students ' * 3)
        .substring(0, 120);
    await tester.pumpWidget(
      MaterialApp(
        theme: campusTheme(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ProjectOverview(
                compact: true,
                data: {
                  'title': title,
                  'description': 'Survey of campus entrances.',
                  'status': 'Open',
                  'memberCount': 1,
                  'capacity': 3,
                },
              ),
            ),
          ),
        ),
      ),
    );
    final heading = find.text(title);
    expect(tester.widget<Text>(heading).maxLines, isNull);
    expect(tester.getSize(heading).height, greaterThan(100));
    expect(find.text('1/3 members'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'F09 applicant narrative and discussion file card wrap at 360 and double text',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: ListView(
                children: [
                  ProjectApplicantCard(
                    application: {
                      'name': 'A campus researcher with a long name',
                      'preferredRole': 'Field researcher',
                      'state': 'Pending',
                      'skills': ['Spatial design', 'Field research'],
                      'experience': 'Surveyed a campus path',
                      'reason': 'Improve access',
                    },
                    creator: true,
                    date: DateTime(2026, 12, 16),
                    openLink: (_) {},
                    actions: const [],
                  ),
                  ProjectMessageCard(
                    message: const {
                      'own': true,
                      'name': 'Zara',
                      'fileSize': 5000000,
                      'fileType': 'application/pdf',
                      'body': 'Survey map',
                    },
                    when: null,
                    onDownload: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Motivation'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Download PDF · 5.0 MB'), 250);
      expect(find.text('Zara · You'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
