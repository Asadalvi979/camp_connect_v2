import 'package:camp_connect_v2/design/campus_theme.dart';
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
