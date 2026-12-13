import 'dart:async';

import 'package:camp_connect_v2/backend/authorized_refresh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<void> signals;
  late List<Completer<List<int>>> reads;
  late List<List<int>> rendered;
  late List<Object> errors;
  late String session;
  late StreamSubscription<List<int>> sub;
  setUp(() {
    signals = StreamController.broadcast(sync: true);
    reads = [];
    rendered = [];
    errors = [];
    session = 'first';
    sub = authorizedSnapshots<List<int>>(
      read: () {
        final result = Completer<List<int>>();
        reads.add(result);
        return result.future;
      },
      changes: signals.stream,
      session: () => session,
      batch: Duration.zero,
    ).listen(rendered.add, onError: errors.add);
  });
  tearDown(() async {
    await sub.cancel();
    await signals.close();
  });
  Future<void> turn() => Future<void>.delayed(Duration.zero);

  test(
    'duplicate and adjacent signals coalesce, committed rows replace the list',
    () async {
      reads.single.complete([1]);
      await turn();
      for (var i = 0; i < 4; i++) {
        signals.add(null);
      }
      await turn();
      expect(reads.length, 2);
      reads.last.complete([1, 2]);
      await turn();
      expect(rendered, [
        [1],
        [1, 2],
      ]);
    },
  );
  test(
    'one follow-up read fences an older in-flight result after revocation',
    () async {
      signals.add(null);
      signals.add(null);
      expect(reads.length, 1);
      reads.first.complete([1]);
      await turn();
      expect(rendered, isEmpty);
      expect(reads.length, 2);
      reads.last.complete([]);
      await turn();
      expect(rendered, [<int>[]]);
    },
  );
  test(
    'account change and disposal suppress results and queued work',
    () async {
      session = 'second';
      signals.add(null);
      await turn();
      reads.first.complete([7]);
      await turn();
      expect(errors, hasLength(1));
      expect(rendered, isEmpty);
      await sub.cancel();
      signals.add(null);
      await turn();
      expect(reads.length, 1);
    },
  );
  test(
    'missed signal is recovered by manual, resume or foreground reconciliation',
    () async {
      reads.first.complete([]);
      await turn();
      // The durable record changes while the subscription is disconnected.
      expect(rendered.last, isEmpty);
      signals.add(null);
      await turn();
      reads.last.complete([9]);
      await turn();
      expect(rendered.last, [9]);
      expect(reads.length, 2);
    },
  );
}
