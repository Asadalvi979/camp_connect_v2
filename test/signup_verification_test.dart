import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/features/signup_verification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Signup code has one editable input at 320px and text scale $scale',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(320, 710);
        addTearDown(t.view.reset);
        final code = TextEditingController();
        addTearDown(code.dispose);
        final form = GlobalKey<FormState>();
        var verified = false;
        await t.pumpWidget(
          MaterialApp(
            theme: campusTheme(),
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Form(
                      key: form,
                      child: SignupVerification(
                        maskedAddress: 's•••@student.riphahsahiwal.edu.pk',
                        code: code,
                        sentAt: null,
                        busy: false,
                        localMail: true,
                        fromRegistration: false,
                        verify: () {
                          verified = form.currentState!.validate();
                        },
                        resend: () {},
                        back: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.byType(EditableText), findsOneWidget);
        final edit = t.widget<EditableText>(find.byType(EditableText));
        expect(edit.autofillHints, contains(AutofillHints.oneTimeCode));
        expect(edit.keyboardType, TextInputType.number);
        expect(find.textContaining('five minutes after'), findsOneWidget);
        final input = find.byKey(const ValueKey('Verification code'));
        await t.ensureVisible(input);
        await t.enterText(input, '12');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pump();
        expect(verified, isFalse);
        expect(find.text('Enter six digits.'), findsOneWidget);
        await t.enterText(input, '0 12345');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pump();
        expect(code.text, '012345');
        expect(verified, isTrue);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Known send time drives countdown, cooldown and return destination',
    (t) async {
      final code = TextEditingController();
      addTearDown(code.dispose);
      final sent = DateTime.now();
      var back = false;
      Future<void> render(DateTime time) => t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SignupVerification(
                maskedAddress: 's•••@example.test',
                code: code,
                sentAt: time,
                busy: false,
                localMail: false,
                fromRegistration: true,
                verify: () {},
                resend: () {},
                back: () {
                  back = true;
                },
              ),
            ),
          ),
        ),
      );
      await render(sent);
      expect(find.text('05:00'), findsOneWidget);
      expect(
        t
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Resend code in 60s'),
            )
            .onPressed,
        isNull,
      );
      await render(sent.subtract(const Duration(minutes: 6)));
      expect(find.text('00:00'), findsOneWidget);
      expect(
        t
            .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
            .onPressed,
        isNotNull,
      );
      await t.tap(find.text('Back to registration'));
      expect(back, isTrue);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
