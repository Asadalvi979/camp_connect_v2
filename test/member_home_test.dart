import 'package:camp_connect_v2/design/campus_theme.dart';
import 'package:camp_connect_v2/design/member_home_style.dart';
import 'package:camp_connect_v2/features/home_data_cache.dart';
import 'package:camp_connect_v2/features/member_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferences = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUpAll(() async {
    messenger.setMockMethodCallHandler(preferences, (call) async {
      if (call.method == 'getAll') return <String, Object>{};
      throw UnsupportedError(call.method);
    });
    await Supabase.initialize(
      url: 'http://127.0.0.1:1',
      publishableKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        persistSession: false,
        detectSessionInUri: false,
      ),
    );
  });
  tearDownAll(() async {
    await Supabase.instance.dispose();
    messenger.setMockMethodCallHandler(preferences, null);
  });

  testWidgets(
    'Dated session and request stay independently reachable on a narrow Home',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.reset);
      final cache = HomeDataCache();
      await cache.read(
        'overview',
        () async => {
          'sessions': [
            {
              'kind': 'session',
              'id': 'mentor',
              'title': 'Portfolio case study review',
              'subtitle': 'Sara Malik',
              'startsAt': DateTime(2026, 12, 10, 16).millisecondsSinceEpoch,
              'status': 'Confirmed',
              'mode': 'Online',
            },
          ],
          'actions': [
            {
              'kind': 'messages',
              'title': 'Review message request',
              'subtitle': 'Hamza Ahmed',
            },
          ],
          'saved': [
            {'kind': 'resource', 'id': 'sql', 'title': 'SQL notes'},
          ],
        },
      );
      final home = GlobalKey<MemberHomeState>();
      var requestsOpened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: campusTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 740),
              textScaler: TextScaler.linear(1.8),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: MemberHome(
                  key: home,
                  cache: cache,
                  account: const {
                    'name': 'Areeba',
                    'category': 'Junior Student',
                  },
                  onMessages: () => requestsOpened++,
                  onCommunities: () {},
                  onDiscover: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Portfolio case study review'), findsOneWidget);
      expect(find.text('Session details'), findsOneWidget);
      await tester.ensureVisible(find.text('Review request'));
      await tester.tap(find.text('Review request'));
      expect(requestsOpened, 1);
      home.currentState!.goToSection(HomeSection.work);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Saved'));
      await tester.pump();
      expect(find.text('SQL notes'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('Expanded requests and Home search keep separate scroll state', (
    tester,
  ) async {
    final cache = HomeDataCache();
    await cache.read(
      'overview',
      () async => {
        'actions': [
          {
            'kind': 'messages',
            'title': 'Review message request',
            'subtitle': 'Student',
          },
          {
            'kind': 'project',
            'id': 'p',
            'title': 'Review application',
            'subtitle': 'Study Planner',
          },
        ],
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: campusTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            key: const PageStorageKey('workspace-Home'),
            child: MemberHome(
              account: const {'name': 'Student', 'category': 'Junior Student'},
              cache: cache,
              onDiscover: (_) {},
              onCommunities: () {},
              onMessages: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Other requests (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Review application'), findsOneWidget);
    await tester.tap(find.byTooltip('Search Home'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Study Planner');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Review application'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nomatch');
    await tester.pump();
    expect(
      find.text('No matching items in your Home overview.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Review message request'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
