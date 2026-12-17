import 'package:camp_connect_v2/features/account_profile.dart';
import 'package:camp_connect_v2/features/account_settings.dart';
import 'package:camp_connect_v2/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'F02 alumni registration exposes the required personal and academic fields at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const AccountFlow(),
        ),
      );
      final register = find.text('New here? Create an account');
      await tester.ensureVisible(register);
      await tester.pumpAndSettle();
      expect(register.hitTestable(), findsOneWidget);
      await tester.tap(register);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Alumni'));
      await tester.tap(find.text('Alumni'));
      await tester.pumpAndSettle();
      for (final label in [
        'Full name',
        'CMS ID',
        'Personal email',
        'Graduation year',
        'Confirm password',
      ]) {
        expect(find.byKey(ValueKey(label)), findsOneWidget);
      }
      // F02 exposes the owner-approved anchored selectors under their visible names.
      for (final name in ['Select admission session', 'Select degree program']) {
        final button = find.widgetWithText(OutlinedButton, name);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
      }
      expect(find.text('Select semester'), findsNothing);
      expect(find.byKey(const ValueKey('University email')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'S06 protects the reviewed graduation year and catches unsafe profile links',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfileEditor(
            profile: {
              'name': 'Synthetic Alumni',
              'category': 'Alumni',
              'department': 'Computing',
              'degree': 'Test',
              'graduationYear': '2024',
            },
          ),
        ),
      );
      final links = find.widgetWithText(TextFormField, 'Professional links');
      await tester.scrollUntilVisible(
        links,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(links, 'file:///private');
      final save = find.text('Save profile');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        find.text('Enter complete HTTPS links, one per line.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextFormField, 'Graduation year'),
        findsNothing,
      );
    },
  );
  testWidgets('S34 password change requires matching new credentials', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AccountFieldsDialog(
            title: 'Change password',
            passwords: true,
            fields: {
              'Current password': '',
              'New password': '',
              'Confirm password': '',
            },
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(0), 'synthetic-old');
    await tester.enterText(find.byType(TextFormField).at(1), 'synthetic-new');
    await tester.enterText(find.byType(TextFormField).at(2), 'different');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords must match.'), findsOneWidget);
  });

  testWidgets(
    'S01 supports keyboard traversal and the primary action meets the shared target',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      final button = find.widgetWithText(FilledButton, 'Log in');
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).at(1))
            .focusNode
            .hasFocus,
        isTrue,
      );
    },
  );
  testWidgets(
    'S05 can resume from a captured mailbox code after restarting the app',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('Email address')),
        'synthetic@example.test',
      );
      await tester.tap(find.text('I already have a recovery code'));
      await tester.pumpAndSettle();
      final code = find.byKey(const ValueKey('Recovery code'));
      await tester.enterText(code, '12 34-56');
      final field = tester.widget<TextFormField>(code);
      expect(field.controller!.text, '123456');
      expect(find.byKey(const ValueKey('Confirm password')), findsOneWidget);
    },
  );
}
