import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'authorized_refresh.dart';
import 'campus_backend.dart';

typedef CampusItem = Map<String, dynamic>;
typedef ReadCampusPage = Future<List<CampusItem>> Function(
  CampusItem? after,
  int limit,
);

/// A visible window of up to three pages. Every reconciliation rebuilds the
/// whole window under current authorization, including previously loaded pages.
class CampusPages extends ChangeNotifier {
  CampusPages(
    this.read, {
    this.size = 20,
    Stream<void>? changes,
    String? Function()? session,
  }) {
    final local = requests.stream;
    final merged = Stream<void>.multi((sink) {
      final shared = (changes ?? communityAccessChanges()).listen(
        (_) => sink.addSync(null),
      );
      final own = local.listen((_) => sink.addSync(null));
      sink.onCancel = () async {
        await own.cancel();
        await shared.cancel();
      };
    });
    final current = session ?? () => campusReadSession;
    final owner = current();
    subscription =
        authorizedSnapshots(
          read: _window,
          changes: merged,
          session: current,
        ).listen(
          (page) {
            rows = page.rows;
            more = page.more;
            busy = false;
            error = false;
            accessDenied = false;
            notifyListeners();
          },
          onError: (Object cause) {
            accessDenied =
                owner == null ||
                current() != owner ||
                (cause is PostgrestException &&
                    const {
                      '42501',
                      'PGRST301',
                      'PGRST302',
                      'PGRST303',
                    }.contains(cause.code));
            rows = [];
            more = false;
            busy = false;
            start = null;
            pages = 1;
            error = true;
            notifyListeners();
          },
        );
  }
  final ReadCampusPage read;
  final int size;
  final requests = StreamController<void>.broadcast(sync: true);
  late final StreamSubscription<dynamic> subscription;
  List<CampusItem> rows = [];
  bool more = false, busy = true, error = false;
  bool accessDenied = false;
  int pages = 1;
  CampusItem? start;
  Future<({List<CampusItem> rows, bool more})> _window() async {
    final count = pages;
    var cursor = start;
    final items = <CampusItem>[];
    var hasNext = false;
    for (var i = 0; i < count; i++) {
      final page = await read(cursor, size + 1);
      items.addAll(page.take(size));
      hasNext = page.length > size;
      if (!hasNext) break;
      cursor = items.last;
    }
    return (rows: items, more: hasNext);
  }

  void refresh({bool newest = false}) {
    if (newest) {
      start = null;
      pages = 1;
    }
    busy = true;
    requests.add(null);
    notifyListeners();
  }

  void next() {
    if (busy || !more || rows.isEmpty) return;
    if (pages == 3) {
      final boundary = rows[size - 1];
      start = {
        for (final key in ['id', 'stamp', 'kind', 'group'])
          if (boundary.containsKey(key)) key: boundary[key],
      };
    } else {
      pages++;
    }
    refresh();
  }

  @override
  void dispose() {
    unawaited(subscription.cancel());
    unawaited(requests.close());
    super.dispose();
  }
}

Future<List<CampusItem>> campusPage(
  String method,
  Map<String, dynamic> params,
) async {
  final raw = await campusClient.rpc(method, params: params) as List;
  return raw.map((r) => Map<String, dynamic>.from(r as Map)).toList();
}
