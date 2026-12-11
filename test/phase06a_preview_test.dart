import 'package:camp_connect_v2/main_preview06a.dart';
import 'package:camp_connect_v2/preview06a/feed.dart';
import 'package:camp_connect_v2/preview06a/home.dart';
import 'package:camp_connect_v2/preview06a/review.dart';
import 'package:camp_connect_v2/preview06a/system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> preview(
  WidgetTester t,
  Size size, {
  String view = '',
  bool alumni = false,
  double scale = 1,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(CampusDesignPreview(view: view, alumni: alumni));
  await t.pumpAndSettle();
}

void main() {
  for (final size in [
    const Size(360, 800),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets(
      'Feed, navigation and hit area at ${size.width} × ${size.height}',
      (t) async {
        await preview(t, size);
        expect(find.text('Campus feed'), findsOneWidget);
        final scaffold = t.widget<Scaffold>(find.byType(Scaffold).first);
        expect(
          scaffold.bottomNavigationBar != null,
          size.width < Journal.compact,
        );
        expect(scaffold.drawer != null, size.width < Journal.compact);
        final feed = t.getRect(find.byType(ComposerEntry));
        final support = t.getRect(find.byType(SupportColumn));
        if (size.width >= Journal.aside) {
          expect(support.left, greaterThan(feed.right));
        } else {
          expect(support.top, greaterThan(feed.bottom));
        }
        expect(
          t.getSize(find.byTooltip('Notifications')).shortestSide,
          greaterThanOrEqualTo(48),
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('Double text scale and long post remain readable at 360', (
    t,
  ) async {
    await preview(t, const Size(360, 800), scale: 2);
    expect(t.takeException(), isNull);
    await t.tap(find.byTooltip('All destinations'));
    await t.pumpAndSettle();
    expect(find.text('Communities'), findsWidgets);
    expect(t.takeException(), isNull);
    final data = SamplePost(
      'Ayesha Noor Muhammad Khan from the research group',
      'AN',
      'General Campus',
      'now',
      List.filled(12, 'Long description about a project.').join(' '),
      1,
      0,
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: PostCard(data, open: (_) {})),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(data.name), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Student and Alumni use different request summaries', (t) async {
    await preview(t, const Size(1440, 900));
    expect(find.text('View my request →'), findsOneWidget);
    await t.tap(find.byTooltip('Preview options'));
    await t.pumpAndSettle();
    await t.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Alumni view'),
    );
    await t.pumpAndSettle();
    expect(find.text('Review requests →'), findsOneWidget);
    expect(find.text('Hassan Ali'), findsOneWidget);
    await t.tap(find.text('Communities').first);
    await t.pumpAndSettle();
    expect(find.text('Back to feed'), findsOneWidget);
  });
  testWidgets(
    'Tab and Enter open the destination menu, Escape returns to Home',
    (t) async {
      await preview(t, const Size(390, 844));
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(
        t.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
        isTrue,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(
        t.state<ScaffoldState>(find.byType(Scaffold)).isDrawerOpen,
        isFalse,
      );
    },
  );
  testWidgets(
    'Filters, repeated reactions and reduced-motion gallery operate locally',
    (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await preview(t, const Size(1440, 900));
      await t.tap(find.text('Notices'));
      await t.pumpAndSettle();
      expect(find.text('Academic Office'), findsOneWidget);
      expect(find.text('Zoya Ahmed'), findsNothing);
      await t.tap(find.text('All posts'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byTooltip('Next image'));
      await t.tap(find.byTooltip('Next image'));
      await t.pump();
      expect(find.textContaining('2 of 2'), findsOneWidget);
      await t.tap(find.byTooltip('Previous image'));
      await t.pump();
      expect(find.textContaining('1 of 2'), findsOneWidget);
      await t.ensureVisible(find.text('Like · 18'));
      await t.tap(find.text('Like · 18'));
      await t.pump();
      await t.tap(find.text('Liked · 19'));
      await t.pump();
      expect(find.text('Like · 18'), findsOneWidget);
    },
  );
  testWidgets(
    'Project form reports required fields; image-only post can be reviewed',
    (t) async {
      await preview(t, const Size(1440, 900));
      await t.tap(find.text('Project').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Preview'));
      await t.pumpAndSettle();
      expect(find.text('Enter expected outcome.'), findsOneWidget);
      expect(find.text('Review sample'), findsNothing);
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
      await t.tap(find.text('Photo'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Move Workshop discussion earlier'));
      await t.pump();
      await t.tap(find.text('Preview'));
      await t.pumpAndSettle();
      expect(find.text('Image 1 · Workshop discussion'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('All twelve recovery states include plain-language explanation', (
    t,
  ) async {
    await preview(t, const Size(768, 1024), view: 'states');
    for (final state in DraftVisual.values) {
      expect(find.text(state.label), findsOneWidget);
      expect(find.text(state.help), findsOneWidget);
    }
    expect(t.takeException(), isNull);
  });
  testWidgets('All direction boards and component selector render', (t) async {
    await preview(t, const Size(1440, 900), view: 'boards');
    for (final d in directions) {
      expect(find.text(d.name), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump();
    await t.pumpWidget(const CampusDesignPreview(view: 'components'));
    await t.pumpAndSettle();
    expect(find.byType(StatusSample), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Transitions preserve Home on both sides of each breakpoint', (
    t,
  ) async {
    await preview(t, const Size(679, 900));
    for (final width in [679, 680, 1119, 1120, 1279, 1280]) {
      t.view.physicalSize = Size(width.toDouble(), 900);
      await t.pumpAndSettle();
      final shell = t.widget<Scaffold>(find.byType(Scaffold).first);
      expect(shell.bottomNavigationBar != null, width < 680);
      expect(find.text('Campus feed'), findsOneWidget);
      final feed = t.getRect(find.byType(ComposerEntry)),
          support = t.getRect(find.byType(SupportColumn));
      expect(support.left > feed.right, width >= 1280);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets(
    'Mobile Home offers labelled touch targets in the semantics tree',
    (t) async {
      final semantics = t.ensureSemantics();
      try {
        await preview(t, const Size(390, 844));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  test(
    'Foreground, status, focus and field boundaries meet contrast thresholds',
    () {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance(), y = b.computeLuminance();
        return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
      }

      for (final bg in [Journal.paper, Journal.surface]) {
        for (final c in [
          Journal.ink,
          Journal.muted,
          Journal.navy,
          Journal.error,
          Journal.warning,
          Journal.info,
          Journal.success,
        ]) {
          expect(contrast(c, bg), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(Journal.outline, bg), greaterThanOrEqualTo(3));
        expect(contrast(Journal.focus, bg), greaterThanOrEqualTo(3));
      }
      expect(
        contrast(Journal.goldLight, Journal.selected),
        greaterThanOrEqualTo(4.5),
      );
      expect(primaryNav.length, 5);
    },
  );
}
