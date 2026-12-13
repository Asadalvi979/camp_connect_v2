import 'dart:async';

import 'package:camp_connect_v2/backend/campus_backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Group extends CampusRef {
  _Group() : super('communities', 'coding');
  int reads = 0;

  @override
  Future<CampusRecord> get() async => CampusRecord(id, {'revision': ++reads});
}

class _Posts extends CampusQuery {
  _Posts() : super('communities/coding/posts');
  final requests = <Completer<CampusRows>>[];

  @override
  Future<CampusRows> get() {
    final result = Completer<CampusRows>();
    requests.add(result);
    return result.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferences = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUpAll(() async {
    messenger.setMockMethodCallHandler(
      preferences,
      (call) async => <String, Object>{},
    );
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
    'foreground resume rereads once after the background fallback pauses',
    (tester) async {
      final group = _Group();
      final snapshots = group.snapshots();
      await tester.pumpWidget(
        MaterialApp(
          home: StreamBuilder<CampusRecord>(
            stream: snapshots,
            builder: (_, value) => Text('Revision ${value.data?['revision']}'),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Revision 1'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 65));
      expect(group.reads, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.text('Revision 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 65));
      expect(group.reads, 2);
    },
  );

  testWidgets(
    'a cached community stream refreshes when its header scrolls back into view',
    (tester) async {
      final group = _Group();
      final snapshots = group.snapshots();
      final scroll = ScrollController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              controller: scroll,
              itemExtent: 350,
              itemCount: 20,
              itemBuilder: (_, index) => index == 0
                  ? StreamBuilder<CampusRecord>(
                      stream: snapshots,
                      builder: (_, snapshot) =>
                          Text('Group revision ${snapshot.data?['revision']}'),
                    )
                  : Text('Post $index'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Group revision 1'), findsOneWidget);
      scroll.jumpTo(3000);
      await tester.pump();
      expect(find.byType(StreamBuilder<CampusRecord>), findsNothing);
      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Group revision 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      scroll.dispose();
    },
  );

  test(
    'overlapping post listeners clean up independently during a pending read',
    () async {
      final posts = _Posts();
      final snapshots = posts.snapshots();
      final stale = <CampusRows>[];
      final first = snapshots.listen(stale.add);
      final current = snapshots.first;
      await first.cancel();
      posts.requests.first.complete(CampusRows([CampusRow('old', {})]));
      posts.requests.last.complete(CampusRows([CampusRow('new', {})]));
      expect((await current).docs.single.id, 'new');
      expect(stale, isEmpty);
    },
  );
}
