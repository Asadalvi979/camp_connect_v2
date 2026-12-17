import 'package:camp_connect_v2/features/message_components.dart';
import 'package:camp_connect_v2/features/notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'S30 dense history directs keyboard and touch actions to the selected message',
    (t) async {
      String? removed;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                for (int i = 0; i < 8; i++)
                  MessageBubble(
                    key: ValueKey('message-$i'),
                    messageId: 'message-$i',
                    mine: i.isEven,
                    content: 'Shared reading',
                    time: '09:15',
                    onDeleteForMe: () => removed = 'message-$i',
                    onDeleteForEveryone: i.isEven
                        ? () => removed = 'global-$i'
                        : null,
                  ),
              ],
            ),
          ),
        ),
      );
      final target = find.byKey(const ValueKey('message-4'));
      final options = find.descendant(
        of: target,
        matching: find.byTooltip('Message options'),
      );
      await t.ensureVisible(options);
      await t.tap(options);
      await t.pumpAndSettle();
      await t.tap(find.text('Delete for everyone'));
      await t.pumpAndSettle();
      expect(removed, 'global-4');
      await t.longPress(
        find.descendant(
          of: find.byKey(const ValueKey('message-3')),
          matching: find.text('09:15'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Delete for everyone'), findsNothing);
      expect(find.text('Delete for me'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Delete for me'), findsNothing);
    },
  );

  testWidgets(
    'S30 desktop Enter sends once and IME or Shift+Enter stays in the editor',
    (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final controller = TextEditingController(text: 'Seminar');
      try {
        var count = 0;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ChatComposer(
                controller: controller,
                busy: false,
                pending: false,
                keyboardOpen: false,
                onSend: () => count++,
              ),
            ),
          ),
        );
        await t.tap(find.byType(TextField));
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(count, 1);
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        expect(count, 1);
        t.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: 'Seminar',
            selection: TextSelection.collapsed(offset: 3),
            composing: TextRange(start: 0, end: 4),
          ),
        );
        await t.pump();
        expect(controller.value.composing.isCollapsed, isFalse);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(count, 1);
        await t.pumpWidget(const SizedBox());
      } finally {
        controller.dispose();
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'S28 shell contains notification counts at all owner review widths and text sizes',
    (t) async {
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final width in [320, 360, 390, 768, 1024, 1440, 1920]) {
        t.view.physicalSize = Size(width.toDouble(), 800);
        for (final scale in [1.0, 2.0]) {
          for (final count in [7, 12, 100]) {
            await t.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: Scaffold(
                    appBar: AppBar(
                      title: const Text('Messages'),
                      actions: [
                        IconButton(
                          onPressed: () {},
                          icon: NotificationCountIcon(count: count),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            final bounds = t.getRect(
              find.text(count >= 100 ? '99+' : '$count'),
            );
            expect(
              t.getRect(find.byType(IconButton)).contains(bounds.bottomRight),
              isTrue,
            );
            expect(bounds.right, lessThanOrEqualTo(width));
            expect(t.takeException(), isNull);
          }
        }
      }
    },
  );
}
