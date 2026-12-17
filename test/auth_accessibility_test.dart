import 'package:camp_connect_v2/design/auth_brand_panel.dart';
import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Keyboard can select both registration roles with visible labels and large targets',
    (tester) async {
      var role = 'Student';
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, change) => RegistrationRoleChoice(
                value: role,
                onChanged: (next) => change(() => role = next),
              ),
            ),
          ),
        ),
      );
      final buttons = find.byType(OutlinedButton);
      expect(buttons, findsNWidgets(2));
      expect(tester.getSize(buttons.last).height, greaterThanOrEqualTo(48));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(role, 'Alumni');
      expect(
        tester.getSemantics(buttons.last).getSemanticsData().label,
        contains('Alumni'),
      );
    },
  );
  testWidgets(
    'Compact auth scrolls above keyboard at double text size and reduced motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: AuthShell(
            title: 'Join your campus',
            routeName: 'register',
            form: Column(
              children: [
                const Text(
                  'An extended registration message for a student with an unusually long email address.',
                ),
                const TextField(
                  decoration: InputDecoration(labelText: 'University email'),
                ),
                FilledButton(onPressed: () {}, child: const Text('Continue')),
              ],
            ),
          ),
        ),
      );
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byType(FilledButton)).dy,
        lessThanOrEqualTo(380),
      );
      expect(
        find.byType(Image),
        findsOneWidget,
        reason: 'The crest is the only authentication image.',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
