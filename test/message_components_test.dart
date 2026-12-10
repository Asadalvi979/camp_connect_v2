import 'package:camp_connect_v2/features/message_components.dart';
import 'package:camp_connect_v2/features/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Inbox unread badge fits narrow layouts at large text sizes', (
    tester,
  ) async {
    for (final width in [280.0, 360.0]) {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: campusTheme(),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: SingleChildScrollView(
                  child: SizedBox(
                    width: width,
                    child: ConversationTile(
                      name: 'Hamza Ahmed',
                      role: const StatusPill('Senior Student'),
                      preview: 'Let us discuss the project timeline and campus resources.',
                      time: '6/12 · 10:30',
                      unread: 105,
                      onTap: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('99+ unread'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });
  testWidgets(
    'Messages wrap on small screens, show receipts and expose reply/report',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var replied = false, reported = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  MessageBubble(
                    content: 'A message with a long explanation about our campus project.',
                    mine: false,
                    time: '10:30 AM',
                    quote: const MessageQuote(
                      author: 'Mentor with a long name',
                      content: 'An earlier question about the project',
                    ),
                    onReply: () => replied = true,
                    onReport: () => reported = true,
                  ),
                  const MessageBubble(
                    content: 'Thank you!',
                    mine: true,
                    read: true,
                    time: '10:31 AM',
                  ),
                  const MessageBubble(
                    content: 'One more question',
                    mine: true,
                    time: '10:32 AM',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);
      await tester.tap(find.byTooltip('Message options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reply'));
      await tester.pumpAndSettle();
      expect(replied, isTrue);
      await tester.tap(find.byTooltip('Message options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report message'));
      await tester.pumpAndSettle();
      expect(reported, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Latest message and Send stay in reach above the phone keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.reset);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      int sent = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              appBar: AppBar(title: const Text('Conversation')),
              body: Column(
                children: [
                  Expanded(
                    child: ListView(
                      reverse: true,
                      children: const [
                        MessageBubble(
                          content: 'Latest message',
                          mine: false,
                          time: '10:30',
                        ),
                      ],
                    ),
                  ),
                  ChatComposer(
                    controller: controller,
                    busy: false,
                    pending: false,
                    keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
                    onSend: () => sent++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      final send = find.byTooltip('Send message');
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.send_rounded),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.enterText(
        field,
        'A draft that wraps across several lines on a narrow phone.',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).maxLines, 2);
      expect(tester.getBottomRight(send).dy, lessThanOrEqualTo(440));
      expect(find.text('Latest message').hitTestable(), findsOneWidget);
      await tester.tap(send);
      expect(sent, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Removed messages hide quotes and reply actions', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            content: 'Message removed by moderation.',
            mine: false,
            removed: true,
            time: '10:30 AM',
            quote: MessageQuote(
              author: 'Private author',
              content: 'Removed content',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Removed content'), findsNothing);
    expect(find.byTooltip('Message options'), findsNothing);
  });
}
