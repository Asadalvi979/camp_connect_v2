import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/features/community_composer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'A prompt keeps the draft and only publishes after explicit submission',
    (tester) async {
      final sent = <String>[];
      var failFirst = true;
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => CommunityComposer(
                    heading: 'New post',
                    title: '',
                    body: 'My draft',
                    allowPrompts: true,
                    submitLabel: 'Publish',
                    onSubmit: (_, body, _, _) async {
                      if (failFirst) {
                        failFirst = false;
                        throw StateError('offline');
                      }
                      sent.add(body);
                    },
                  ),
                ),
                child: const Text('Compose'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Compose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start with a prompt'));
      await tester.pumpAndSettle();
      const prompt = 'What topic would you like help with this week?';
      await tester.tap(find.text(prompt));
      await tester.pumpAndSettle();
      final body = find.byType(TextFormField).last;
      expect(
        tester.widget<TextFormField>(body).controller!.text,
        'My draft\n\n$prompt',
      );
      expect(sent, isEmpty);
      await tester.enterText(body, 'Edited question');
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextFormField>(body).controller!.text,
        'Edited question',
      );
      expect(sent, isEmpty);
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(sent, ['Edited question']);
      expect(find.byType(CommunityComposer), findsNothing);
    },
  );

  testWidgets(
    'Prompt menu and publish remain usable on a narrow phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? published;
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => CommunityComposer(
                    heading: 'New post',
                    title: '',
                    submitLabel: 'Publish',
                    allowPrompts: true,
                    onSubmit: (_, body, _, _) async {
                      published = body;
                    },
                  ),
                ),
                child: const Text('Compose'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Compose'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start with a prompt'));
      await tester.tap(find.text('Start with a prompt'));
      await tester.pumpAndSettle();
      const question = 'What topic would you like help with this week?';
      await tester.tap(find.text(question));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Publish'));
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(published, question);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reply requires text and cancellation discards the unsent draft',
    (tester) async {
      var sent = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => CommunityComposer(
                    heading: 'Reply to post',
                    submitLabel: 'Send reply',
                    onSubmit: (_, _, _, _) async {
                      sent = true;
                    },
                  ),
                ),
                child: const Text('Reply'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(find.text('Start with a prompt'), findsNothing);
      await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      expect(find.text('Write something first.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Draft reply');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(sent, isFalse);
      expect(find.byType(CommunityComposer), findsNothing);
    },
  );
}
