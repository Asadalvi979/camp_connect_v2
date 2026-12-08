import 'dart:async';

import 'package:camp_connect_v2/features/home_data_cache.dart';
import 'package:camp_connect_v2/features/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Changing groups invalidates old overview requests and keeps suggestions cached', () async {
    final cache = HomeDataCache();
    await cache.read('recommendations', () async => {'item': 'mentor'});
    final old = Completer<Map<String, dynamic>>();
    final pending = cache.read('overview', () => old.future);
    cache.invalidate('overview');
    await cache.read('overview', () async => {'group': 'new'});
    old.complete({'group': 'old'});
    await pending;
    expect(cache.peek('overview')?['group'], 'new');
    expect(cache.peek('recommendations')?['item'], 'mentor');
  });
  test(
    'Home cache coalesces calls, expires, refreshes and isolates sessions',
    () async {
      var now = DateTime(2026);
      final cache = HomeDataCache(now: () => now);
      var calls = 0;
      final response = Completer<Map<String, dynamic>>();
      Future<Map<String, dynamic>> fetch() {
        calls++;
        return response.future;
      }

      final first = cache.read('home', fetch);
      final second = cache.read('home', fetch);
      response.complete({'version': 1});
      await Future.wait([first, second]);
      await cache.read('home', fetch);
      expect(calls, 1);
      expect(HomeDataCache().peek('home'), isNull);
      now = now.add(const Duration(seconds: 46));
      await cache.read('home', fetch);
      expect(calls, 2);
      await cache.read('home', fetch, force: true);
      expect(calls, 3);
      await expectLater(
        cache.read(
          'home',
          () async => throw StateError('offline'),
          force: true,
        ),
        throwsStateError,
      );
      expect(cache.peek('home')!['version'], 1);
      await cache.read('home', fetch, force: true);
      expect(calls, 4);
    },
  );

  testWidgets(
    'Skeleton fits narrow/short views, labels loading and honors reduced motion',
    (tester) async {
      final semantics = tester.ensureSemantics();

      for (final reduced in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: campusTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                disableAnimations: reduced,
                textScaler: TextScaler.linear(2),
              ),
              child: const Center(
                child: SizedBox(
                  width: 280,
                  height: 180,
                  child: CampusLoading(label: 'Loading test content'),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.bySemanticsLabel('Loading test content'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final fade = tester.widget<FadeTransition>(
          find.descendant(
            of: find.byType(CampusLoading),
            matching: find.byType(FadeTransition),
          ),
        );
        final before = fade.opacity.value;
        await tester.pump(const Duration(milliseconds: 300));
        if (reduced) {
          expect(fade.opacity.value, before);
        } else {
          expect(fade.opacity.value, isNot(before));
        }
      }
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    },
  );
}
