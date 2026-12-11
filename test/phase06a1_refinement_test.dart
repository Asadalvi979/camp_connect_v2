import 'package:camp_connect_v2/main_preview06a1.dart';
import 'package:camp_connect_v2/preview06a/system.dart';
import 'package:camp_connect_v2/preview06a1/forms.dart';
import 'package:camp_connect_v2/preview06a1/home.dart';
import 'package:camp_connect_v2/preview06a1/posts.dart';
import 'package:camp_connect_v2/preview06a1/media.dart';
import 'package:camp_connect_v2/preview06a1/showcase.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> start(
  WidgetTester t, {
  Size size = const Size(390, 844),
  String view = '',
  bool sample = false,
  bool large = false,
  bool alumni = false,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    RefinementPreview(
      view: view,
      sample: sample,
      largeText: large,
      alumni: alumni,
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder item) async {
  await t.ensureVisible(item);
  await t.tap(item);
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    final serif = FontLoader('Liberation Serif')
      ..addFont(rootBundle.load('assets/fonts/LiberationSerif-Regular.ttf'));
    await Future.wait([inter.load(), serif.load()]);
  });
  for (final size in [
    const Size(360, 800),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets('Home signature and immediate campus action at ${size.width}', (
      t,
    ) async {
      await start(t, size: size);
      expect(find.byType(CampusSignature), findsWidgets);
      expect(
        t.getRect(find.text('My request')).bottom,
        lessThan(t.getRect(find.byType(FeedCard).first).top),
      );
      if (size.width < 680) {
        final brand = t.widget<Text>(find.text('CampConnect').first);
        expect(brand.maxLines, 1);
        expect(brand.softWrap, false);
        expect(t.getRect(find.byType(FeedCard).first).top, lessThan(245));
        await tap(t, find.byTooltip('Campus destinations'));
        expect(find.text('Announcements'), findsWidgets);
      } else {
        expect(find.text('Search campus'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'Alumni requests and secondary destinations without feed scrolling',
    (t) async {
      await start(t, alumni: true);
      await tap(t, find.text('2 requests'));
      expect(find.text('2 incoming portfolio review requests'), findsOneWidget);
      await tap(t, find.byTooltip('Campus destinations'));
      await tap(t, find.text('Resources').first);
      expect(find.text('Research methods guide'), findsOneWidget);
    },
  );
  testWidgets(
    'Filters retain reactions and exclude unauthorized posting actions',
    (t) async {
      await start(t, size: const Size(1440, 900));
      await tap(t, find.text('Like · 18'));
      await tap(t, find.text('Notices'));
      expect(find.text('Alina Farooq'), findsNothing);
      expect(find.text('Academic Office'), findsOneWidget);
      await tap(t, find.text('My communities'));
      expect(find.text('Liked · 19'), findsOneWidget);
      expect(find.text('Maira Khan'), findsOneWidget); // sidebar identity
      await tap(t, find.byTooltip('Post options for Alina Farooq'));
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      await tap(t, find.text('All posts'));
      await tap(t, find.byTooltip('Post options for Maira Khan'));
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byTooltip('Bookmark post'), findsNothing);
    },
  );
  testWidgets(
    'Phone 200% form fits the keyboard and keeps a persistent review action',
    (t) async {
      await start(t, view: 'post', large: true, sample: true);
      await tap(t, find.byKey(const ValueKey('Post text')));
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      final action = find.widgetWithText(FilledButton, 'Preview post');
      expect(t.getRect(action).bottom, lessThanOrEqualTo(544));
      expect(t.takeException(), isNull);
      await tap(t, action);
      expect(find.text('Review post'), findsOneWidget);
    },
  );
  testWidgets(
    'Post validates audience and content, preserves image-only order through review',
    (t) async {
      await start(t, view: 'post', sample: true);
      await t.enterText(find.byKey(const ValueKey('Post text')), '');
      await t.pump();
      await tap(t, find.byTooltip('Move image 2 earlier'));
      await tap(t, find.text('Preview post'));
      await t.ensureVisible(find.byType(PageView));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Open image 1 of 2, Workshop discussion'),
        findsOneWidget,
      );
      await tap(t, find.byTooltip('Next image'));
      expect(
        find.bySemanticsLabel('Open image 2 of 2, Library route sketch'),
        findsOneWidget,
      );
      await tap(t, find.text('Back to editing'));
      await tap(t, find.byTooltip('Remove image 2'));
      await tap(t, find.byTooltip('Remove image 1'));
      await tap(t, find.text('Preview post'));
      expect(find.text('Write something or add an image.'), findsWidgets);
    },
  );
  testWidgets('Empty project identifies the missing F04 groups', (t) async {
    await start(t, view: 'project');
    await tap(t, find.text('Preview project'));
    expect(find.text('Check 7 fields'), findsOneWidget);
    expect(find.text('Enter or select available team roles.'), findsWidgets);
  });
  testWidgets(
    'Project draft restores after save and exit for the same review member',
    (t) async {
      await start(t);
      await tap(t, find.byTooltip('Create a project'));
      await t.enterText(
        find.byKey(const ValueKey('Project title')),
        'Campus access guide',
      );
      await t.pump();
      await tap(t, find.text('Save and exit'));
      await tap(t, find.byTooltip('Create a project'));
      expect(find.text('Campus access guide'), findsOneWidget);
      expect(find.textContaining('Saved for this session'), findsWidgets);
      await tap(t, find.byTooltip('Close editor'));
      await tap(t, find.byTooltip('Design preview options'));
      await tap(t, find.widgetWithText(PopupMenuItem<String>, 'Alumni'));
      expect(find.text('2 requests'), findsOneWidget);
      await tap(t, find.byTooltip('Create a project'));
      expect(find.text('Campus access guide'), findsNothing);
    },
  );
  testWidgets(
    'Editing a restored project preserves skills and snapshot through preview',
    (t) async {
      await start(
        t,
        view: 'project',
        sample: true,
        size: const Size(1440, 900),
      );
      await tap(t, find.byTooltip('Remove Flutter'));
      await tap(t, find.text('Preview project'));
      expect(find.text('Project preview'), findsOneWidget);
      expect(find.text('Field research'), findsOneWidget);
      expect(find.text('Researcher, Developer'), findsOneWidget);
      await tap(t, find.text('Back to editing'));
      expect(find.byTooltip('Remove Field research'), findsOneWidget);
    },
  );
  testWidgets('Desktop post dialog restores keyboard focus to its trigger', (
    t,
  ) async {
    await start(t, size: const Size(1440, 900));
    final trigger = find.widgetWithText(TextButton, 'Write a community post');
    final focus = Focus.of(t.element(find.text('Write a community post')));
    focus.requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(focus.hasFocus, true);
    expect(trigger, findsOneWidget);
  });
  testWidgets(
    'Gallery exposes the original aspect, swipe and reduced-motion buttons',
    (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await start(t, view: 'gallery');
      await tap(t, find.byTooltip('Next image'));
      expect(find.text('2 of 2 · Workshop discussion'), findsOneWidget);
      await t.fling(find.byType(PageView), const Offset(350, 0), 1200);
      await t.pumpAndSettle();
      expect(find.text('1 of 2 · Library route sketch'), findsOneWidget);
    },
  );
  testWidgets(
    'Post carousel pages by touch and arrow, opens the selected original and keeps the lightbox position',
    (t) async {
      await start(t);
      final page = find.byType(PageView);
      await t.ensureVisible(page);
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Open image 1 of 2, Library route sketch'),
        findsOneWidget,
      );
      expect(
        t
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_left).first,
            )
            .onPressed,
        isNull,
      );
      await t.fling(page, const Offset(-290, 0), 1000);
      await t.pumpAndSettle();
      final second = find.bySemanticsLabel(
        'Open image 2 of 2, Workshop discussion',
      );
      expect(second, findsOneWidget);
      await tap(t, second);
      expect(find.text('2 of 2 · Workshop discussion'), findsOneWidget);
      final picture = t.widget<Image>(
        find
            .descendant(of: find.byType(Gallery), matching: find.byType(Image))
            .first,
      );
      expect(picture.fit, BoxFit.contain);
      await tap(t, find.byTooltip('Previous image'));
      await tap(t, find.byTooltip('Close photo viewer'));
      expect(
        find.bySemanticsLabel('Open image 1 of 2, Library route sketch'),
        findsOneWidget,
      );
      await tap(t, find.byTooltip('Next image'));
      expect(second, findsOneWidget);
    },
  );
  testWidgets(
    'Scoped keyboard controls traverse three photos in upload order and Escape restores focus',
    (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const PostMedia([
              SampleImage.workshop,
              SampleImage.walk,
              SampleImage.sketch,
            ]),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      expect(
        find.bySemanticsLabel('Open image 2 of 3, Photo walk invitation'),
        findsOneWidget,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pump();
      final last = find.bySemanticsLabel(
        'Open image 3 of 3, Library route sketch',
      );
      expect(last, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(find.text('3 of 3 · Library route sketch'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(find.text('2 of 3 · Photo walk invitation'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(Gallery), findsNothing);
      expect(
        find.bySemanticsLabel('Open image 2 of 3, Photo walk invitation'),
        findsOneWidget,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pump();
      expect(
        find.bySemanticsLabel('Open image 1 of 3, Workshop discussion'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Trackpad pans the card and vertical scrolling still reaches the rest of Home',
    (t) async {
      await start(t, size: const Size(1024, 768));
      final page = find.byType(PageView);
      await t.ensureVisible(page);
      await t.pumpAndSettle();
      final startPoint = t.getCenter(page);
      final gesture = await t.createGesture(kind: PointerDeviceKind.trackpad);
      await gesture.panZoomStart(startPoint);
      for (final delta in [-40.0, -180.0, -460.0]) {
        await gesture.panZoomUpdate(startPoint, pan: Offset(delta, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await gesture.panZoomEnd();
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Open image 2 of 2, Workshop discussion'),
        findsOneWidget,
      );
      final before = t.getTopLeft(page).dy;
      await t.drag(page, const Offset(0, -180));
      await t.pumpAndSettle();
      expect(t.getTopLeft(page).dy, lessThan(before));
    },
  );
  testWidgets('Small horizontal wheel deltas advance one photo per gesture', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PostMedia([
            SampleImage.sketch,
            SampleImage.workshop,
            SampleImage.walk,
          ]),
        ),
      ),
    );
    await t.pumpAndSettle();
    final center = t.getCenter(find.byType(PageView));
    Future<void> wheel(double dx, int ms) async {
      await t.sendEventToBinding(
        PointerScrollEvent(
          position: center,
          scrollDelta: Offset(dx, 0),
          timeStamp: Duration(milliseconds: ms),
        ),
      );
      await t.pump(const Duration(milliseconds: 12));
    }

    for (int i = 0; i < 18; i++) {
      await wheel(8, 12 * i);
    }
    await t.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Open image 2 of 3, Workshop discussion'),
      findsOneWidget,
    );
    for (int i = 0; i < 9; i++) {
      await wheel(8, 800 + 12 * i);
    }
    await t.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Open image 3 of 3, Photo walk invitation'),
      findsOneWidget,
    );
  });
  testWidgets('Single attachment opens directly with no paging controls', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: PostMedia([SampleImage.walk]))),
    );
    await t.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    expect(find.byTooltip('Next image'), findsNothing);
    await tap(
      t,
      find.bySemanticsLabel('Open image 1 of 1, Photo walk invitation'),
    );
    expect(find.text('1 of 1 · Photo walk invitation'), findsOneWidget);
    expect(find.byTooltip('Previous image'), findsNothing);
  });
  testWidgets('Component gallery loads and all recovery meanings are present', (
    t,
  ) async {
    await start(t, view: 'components');
    await tap(t, find.text('Compare all 12 states'));
    expect(find.byType(RecoveryTile), findsNWidgets(12));
    for (final copy in recoveryCopy.values) {
      expect(find.text(copy.$1), findsOneWidget);
    }
  });
  testWidgets('Home at 200% respects safe areas and long names and content', (
    t,
  ) async {
    t.view.padding = const FakeViewPadding(top: 20, bottom: 16);
    addTearDown(t.view.resetPadding);
    await start(t, large: true, size: const Size(360, 800));
    expect(t.takeException(), isNull);
    expect(
      t.getRect(find.byTooltip('Search campus')).top,
      greaterThanOrEqualTo(20),
    );
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: FeedCard(
                FeedItem(
                  'Ayesha Noor Muhammad Khan from the research group',
                  'AN',
                  campusGroup,
                  'now',
                  List.filled(20, 'Campus access findings').join(' '),
                ),
                member: SampleMember.student,
                interaction: FeedInteraction(),
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Read full post'));
    expect(find.text('Read less'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Refined Home meets mobile target and label checks', (t) async {
    final handle = t.ensureSemantics();
    try {
      await start(t);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      handle.dispose();
    }
  });
  testWidgets('Tablet search opens a campus resource without scrolling Home', (
    t,
  ) async {
    await start(t, size: const Size(768, 1024));
    await tap(t, find.text('Search campus'));
    await t.enterText(find.byType(TextField), 'missing item');
    await t.pump();
    expect(find.text('No matching destinations.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'methods');
    await t.pump();
    await tap(t, find.text('Research methods guide').last);
    expect(find.text('Back to feed'), findsOneWidget);
    expect(find.text('Research methods guide'), findsOneWidget);
  });
  testWidgets('Dirty desktop composer keeps input when discard is cancelled', (
    t,
  ) async {
    await start(t, size: const Size(1440, 900));
    await tap(t, find.text('Write a community post'));
    await t.enterText(find.byKey(const ValueKey('Post text')), 'Keep my draft');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Discard these changes?'), findsOneWidget);
    await tap(t, find.text('Keep editing'));
    expect(find.text('Keep my draft'), findsOneWidget);
    await tap(t, find.byTooltip('Close editor'));
    await tap(t, find.text('Discard changes'));
    expect(find.byType(DraftEditor), findsNothing);
  });
  testWidgets(
    'Calendar returns to the project and optional date can be cleared',
    (t) async {
      await start(
        t,
        view: 'project',
        sample: true,
        size: const Size(1440, 900),
      );
      await tap(t, find.text('Choose date'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tap(t, find.text('OK'));
      expect(find.byTooltip('Clear deadline'), findsOneWidget);
      await tap(t, find.byTooltip('Clear deadline'));
      expect(find.text('Choose date'), findsOneWidget);
    },
  );
  testWidgets('A matching display name does not make someone the author', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedCard(
            const FeedItem(
              'Maira Khan',
              'MK',
              campusGroup,
              'now',
              'Another member with the same name',
            ),
            member: SampleMember.student,
            interaction: FeedInteraction(),
            onDelete: () {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('Post options for Maira Khan'));
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
  });
  for (final width in [390.0, 1440.0]) {
    testWidgets('Editor action targets and text-field height at $width px', (
      t,
    ) async {
      await start(t, size: Size(width, 844), view: 'project');
      for (final finder in [
        find.widgetWithText(FilledButton, 'Preview project'),
        find.widgetWithText(TextButton, 'Save and exit'),
        find.byTooltip('Close editor'),
      ]) {
        final rect = t.getRect(finder);
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.width, greaterThanOrEqualTo(48));
      }
      final field = t.getSize(find.byKey(const ValueKey('Project title')));
      expect(field.height, greaterThanOrEqualTo(48));
    });
  }
  testWidgets('Large-text community selection shows the full community name', (
    t,
  ) async {
    await start(t, view: 'post', sample: true, large: true);
    await tap(t, find.widgetWithText(OutlinedButton, 'Computing Circle'));
    await tap(
      t,
      find.widgetWithText(SimpleDialogOption, 'Photography Society'),
    );
    expect(
      find.widgetWithText(OutlinedButton, 'Photography Society'),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });
  test('F04 validation and semantic foreground contrast', () {
    final project = ProjectDraft.example()
      ..links = 'ftp://campus.invalid/a'
      ..deadline = DateTime(2026, 12, 10);
    expect(
      project.errors(DateTime(2026, 12, 11)).keys,
      unorderedEquals(['Deadline', 'Supporting links']),
    );
    project.links = 'https://campus.invalid/guide';
    project.deadline = DateTime(2027);
    expect(project.errors(DateTime(2026, 12, 11)), isEmpty);
    for (final state in recoveryCopy.keys) {
      final bg = Color.alphaBlend(
        state.color.withValues(alpha: .065),
        Journal.surface,
      );
      expect(
        (bg.computeLuminance() + .05) / (state.color.computeLuminance() + .05),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}
