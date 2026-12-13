import 'package:camp_connect_v2/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Login adapts to mobile and desktop without overflow', (
    tester,
  ) async {
    for (final size in [const Size(390, 844), const Size(1440, 1024)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets(
    'F01 and FR-092 assemble a CMS identifier from catalog selections and require academic fields and confirmation',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      final cms = find.byKey(const ValueKey('Registration number'));
      await tester.enterText(cms, '0044');
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(cms).controller!.text, '0044');
      for (final label in [
        'department',
        'degree program',
        'admission session',
        'semester',
      ]) {
        expect(find.text('Select a $label.'), findsOneWidget);
      }
      expect(find.text('Passwords must match.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Registration dropdowns fit mobile width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('Degree program')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
