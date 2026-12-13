import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' show StorageException;
import 'package:camp_connect_v2/features/community_photos.dart'
    show StoredPostPhoto;
import 'package:camp_connect_v2/design/campus_shell.dart';
import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/design/post_photo_carousel.dart';
import 'package:camp_connect_v2/features/projects.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void viewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  for (final width in [360.0, 680.0, 1120.0]) {
    testWidgets('Member secondary navigation at width $width', (tester) async {
      viewport(tester, Size(width, 900));
      String? destination;
      final primary = ['Home', 'Communities', 'Explore', 'Messages', 'Profile'];
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: CampusShell(
            title: 'Home',
            onLogout: () {},
            destinations: [
              for (final name in primary)
                CampusDestination(
                  name,
                  Icons.home,
                  () {},
                  selected: name == 'Home',
                ),
            ],
            secondary: [
              for (final name in [
                'Resources',
                'Projects',
                'Mentorship',
                'Announcements',
                'Notifications',
                'Settings',
              ])
                CampusDestination(
                  name,
                  Icons.book_outlined,
                  () => destination = name,
                ),
            ],
            child: const Text('Overview'),
          ),
        ),
      );
      if (width < 680) {
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
          hasLength(5),
        );
        await tester.tap(find.byTooltip('Open campus navigation'));
        await tester.pumpAndSettle();
      }
      if (width == 680) {
        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.destinations, hasLength(11));
        await tester.tap(find.byIcon(Icons.book_outlined).at(1));
      } else {
        await tester.tap(find.text('Projects'));
      }
      await tester.pumpAndSettle();
      expect(destination, 'Projects');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Image count, order, keyboard, restored focus and feed offset', (
    t,
  ) async {
    viewport(t, const Size(390, 844));
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    const labels = ['Landscape', 'Portrait', 'Sketch'];
    Widget card(int count) => PostPhotoCarousel(
      count: count,
      description: (i) => labels[i],
      itemBuilder: (_, i) => FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: i.isEven ? 600 : 200,
          height: i.isEven ? 300 : 700,
          child: Text(labels[i]),
        ),
      ),
    );
    for (final count in [0, 1, 2, 3]) {
      await t.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: Scaffold(
            body: ListView(
              controller: scroll,
              children: [
                const SizedBox(height: 690),
                card(count),
                const SizedBox(height: 700),
              ],
            ),
          ),
        ),
      );
      scroll.jumpTo(550);
      await t.pumpAndSettle();
      expect(
        find.byTooltip('Next photo'),
        count > 1 ? findsOneWidget : findsNothing,
      );
      expect(find.byType(PageView), count > 1 ? findsOneWidget : findsNothing);
    }
    final before = scroll.offset;
    await t.tap(find.bySemanticsLabel(RegExp('Open image 1 of 3')));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(find.text('2 / 3'), findsOneWidget);
    await t.drag(find.byType(PageView), const Offset(-320, 0));
    await t.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byTooltip('Close photo viewer'), findsNothing);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(scroll.offset, before);
    final control = t.widget<InkWell>(
      find.byWidgetPredicate(
        (w) => w is InkWell && w.focusNode?.debugLabel == 'Open post image',
      ),
    );
    expect(control.focusNode!.hasFocus, isTrue);
    final center = t.getCenter(find.byType(PageView));
    t.binding.handlePointerEvent(
      PointerScrollEvent(
        position: center,
        scrollDelta: const Offset(-80, 0),
        kind: PointerDeviceKind.trackpad,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('Withdrawing image access removes an open viewer', (t) async {
    final enabled = ValueNotifier(true);
    addTearDown(enabled.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: enabled,
            builder: (_, allowed, _) => PostPhotoCarousel(
              count: 1,
              allowViewer: allowed,
              itemBuilder: (_, _) =>
                  Text(allowed ? 'Authorized' : 'Access revoked'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.bySemanticsLabel(RegExp('Open image 1 of 1')));
    await t.pumpAndSettle();
    expect(find.byTooltip('Close photo viewer'), findsOneWidget);
    enabled.value = false;
    await t.pumpAndSettle();
    expect(find.byTooltip('Close photo viewer'), findsNothing);
    expect(find.text('Access revoked'), findsOneWidget);
  });

  testWidgets(
    'Stored photo distinguishes loading, transient failure and revoked access',
    (t) async {
      var download = Completer<Uint8List>();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StoredPostPhoto(
              path: 'synthetic/photo',
              load: (_) => download.future,
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Loading photo'), findsOneWidget);
      download.completeError(StateError('temporary'));
      await t.pump();
      expect(find.byTooltip('Close photo viewer'), findsNothing);
      download = Completer<Uint8List>();
      await t.tap(find.text('Retry photo'));
      await t.pump();
      download.completeError(
        const StorageException('Denied', statusCode: '403'),
      );
      await t.pump();
      expect(
        find.text('Photo unavailable or access has changed.'),
        findsOneWidget,
      );
      expect(find.text('Retry photo'), findsNothing);
    },
  );

  testWidgets(
    'Project form exposes required-field feedback at double text scale',
    (t) async {
      viewport(t, const Size(360, 800));
      await t.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const ProjectEditor(),
        ),
      );
      await t.tap(find.text('Preview project'));
      await t.pumpAndSettle();
      expect(find.text('Enter project title.'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
