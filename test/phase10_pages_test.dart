import 'dart:async';

import 'package:camp_connect_v2/backend/campus_pages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pagination reauthorizes the loaded window after removal', (
    tester,
  ) async {
    final signals = StreamController<void>.broadcast(sync: true);
    var ids = [5, 4, 3, 2, 1];
    final offsets = <int?>[];
    final pager = CampusPages(
      (after, limit) async {
        final cursor = after?['id'] as int?;
        offsets.add(cursor);
        return [
          for (final id
              in ids.where((n) => cursor == null || n < cursor).take(limit))
            {'id': id},
        ];
      },
      size: 2,
      changes: signals.stream,
      session: () => 'one',
    );
    await tester.pump();
    expect(pager.rows.map((r) => r['id']), [5, 4]);
    pager.next();
    pager.next();
    await tester.pump(const Duration(milliseconds: 81));
    expect(pager.rows.map((r) => r['id']), [5, 4, 3, 2]);
    expect(offsets, [null, null, 4]);
    ids = [6, 3, 1];
    signals.add(null);
    await tester.pump(const Duration(milliseconds: 81));
    expect(pager.rows.map((r) => r['id']), [6, 3, 1]);
    expect(pager.more, false);
    pager.dispose();
    unawaited(signals.close());
    await tester.pump();
  });
  testWidgets(
    'stale page during revocation and account switching is discarded',
    (tester) async {
      final signals = StreamController<void>.broadcast(sync: true);
      final reads = <Completer<List<CampusItem>>>[];
      String session = 'first';
      final pager = CampusPages(
        (_, _) {
          final c = Completer<List<CampusItem>>();
          reads.add(c);
          return c.future;
        },
        changes: signals.stream,
        session: () => session,
      );
      await tester.pump();
      signals.add(null);
      await tester.pump();
      reads.first.complete([
        {'id': 'old'},
      ]);
      await tester.pump();
      expect(pager.rows, isEmpty);
      expect(reads.length, 2);
      reads.last.complete([
        {'id': 'new'},
      ]);
      await tester.pump();
      expect(pager.rows.single['id'], 'new');
      pager.refresh();
      await tester.pump(const Duration(milliseconds: 81));
      session = 'second';
      signals.add(null);
      await tester.pump();
      reads.last.complete([
        {'id': 'private'},
      ]);
      await tester.pump();
      expect(pager.rows, isEmpty);
      expect(pager.error, true);
      expect(pager.accessDenied, true);
      pager.dispose();
      unawaited(signals.close());
      await tester.pump();
    },
  );

  testWidgets('retry after a failed older page uses current permissions', (
    tester,
  ) async {
    final changes = StreamController<void>.broadcast(sync: true);
    var visible = [4, 3, 2, 1];
    final pager = CampusPages(
      (cursor, limit) async {
        if (cursor != null) throw TimeoutException('Second page unavailable');
        return [
          for (final id in visible.take(limit)) {'id': id},
        ];
      },
      size: 2,
      session: () => 'member',
      changes: changes.stream,
    );
    await tester.pump();
    expect(pager.rows.map((row) => row['id']), [4, 3]);
    pager.next();
    await tester.pump(const Duration(milliseconds: 81));
    expect(pager.error, isTrue);
    expect(pager.accessDenied, isFalse);
    expect(pager.rows, isEmpty);
    visible = [3, 1];
    pager.refresh();
    await tester.pump(const Duration(milliseconds: 81));
    expect(pager.rows.map((row) => row['id']), [3, 1]);
    expect(pager.error, isFalse);
    expect(pager.more, isFalse);
    pager.dispose();
    unawaited(changes.close());
    await tester.pump();
  });

  testWidgets(
    'the fourth page drops only the newest page and can return to newest',
    (tester) async {
      final signals = StreamController<void>.broadcast(sync: true);
      final pager = CampusPages(
        (after, size) async {
          final end = after?['id'] as int? ?? 11;
          return [
            for (var id = end - 1; id > 0 && id >= end - size; id--)
              {'id': id, 'content': 'Private text'},
          ];
        },
        size: 2,
        session: () => 'member',
        changes: signals.stream,
      );
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        pager.next();
        await tester.pump(const Duration(milliseconds: 81));
      }
      expect(pager.rows.map((row) => row['id']), [8, 7, 6, 5, 4, 3]);
      expect(pager.start, {'id': 9});
      pager.refresh(newest: true);
      await tester.pump(const Duration(milliseconds: 81));
      expect(pager.rows.map((row) => row['id']), [10, 9]);
      expect(pager.start, isNull);
      pager.dispose();
      unawaited(signals.close());
      await tester.pump();
    },
  );
}
