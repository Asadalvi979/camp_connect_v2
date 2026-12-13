import 'package:camp_connect_v2/features/community_editor.dart';
import 'package:camp_connect_v2/features/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:camp_connect_v2/backend/academic_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

class _Catalog extends CatalogRepository {
  const _Catalog();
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
    items: [
      CatalogItem.fromJson({
        'id': 'synthetic',
        'kind': 'category',
        'name': 'Design',
      }),
    ],
    more: false,
  );
}

void main() {
  testWidgets(
    'Community wizard validates, previews and preserves edits at phone width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: const CommunityEditor(repository: _Catalog()),
        ),
      );
      Future<void> tap(String text) async {
        await tester.pumpAndSettle();
        final target = find.widgetWithText(FilledButton, text);
        await tester.scrollUntilVisible(
          target,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Continue');
      expect(find.text('Enter community name.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'Design circle');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Share and learn together.',
      );
      final picker = find.text('Select category');
      await tester.ensureVisible(picker);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Design'));
      await tester.pumpAndSettle();
      await tap('Continue');
      expect(find.text('Department & rules'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField),
        'Be respectful.\nNo spam.',
      );
      await tap('Continue');
      expect(find.text('Design circle'), findsOneWidget);
      expect(find.text('Be respectful.\nNo spam.'), findsOneWidget);
      expect(find.text('Open joining · Member discussions'), findsOneWidget);
      await tester.scrollUntilVisible(find.widgetWithText(OutlinedButton,'Back'),250,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Back'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Back'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Be respectful.\nNo spam.',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
