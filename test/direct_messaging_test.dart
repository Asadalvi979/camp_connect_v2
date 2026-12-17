import 'package:camp_connect_v2/features/message_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FR-061 a granted attachment-only draft enables Send', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sent = 0;
    Future<void> render({required bool files, bool pending = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ChatComposer(
                controller: controller,
                busy: false,
                pending: pending,
                keyboardOpen: true,
                hasAttachments: files,
                onSend: () => sent++,
                onAttach: () {},
              ),
            ),
          ),
        );
    await render(files: false);
    await tester.tap(find.byTooltip('Send message'));
    expect(sent, 0);
    await render(files: true);
    await tester.tap(find.byTooltip('Send message'));
    expect(sent, 1);
    await render(files: true, pending: true);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    expect(find.byTooltip('Retry message'), findsOneWidget);
  });

  testWidgets(
    'FR-116 received messages and tombstones preserve approved controls at 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: ListView(
                children: [
                  MessageBubble(
                    content: 'Can we review the methods section?',
                    mine: false,
                    time: '09:15',
                    onReport: () {},
                    onDeleteForMe: () {},
                  ),
                  MessageBubble(
                    content: 'Message deleted',
                    mine: true,
                    removed: true,
                    time: '09:17',
                    onDeleteForMe: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Message options').first);
      await tester.pumpAndSettle();
      expect(find.text('Report message'), findsOneWidget);
      expect(find.text('Delete for everyone'), findsNothing);
      await tester.tap(find.text('Delete for me'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Message options').last);
      await tester.pumpAndSettle();
      expect(find.text('Delete for me'), findsOneWidget);
      expect(find.text('Report message'), findsNothing);
      expect(find.text('Reply'), findsNothing);
    },
  );
}
