import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

export 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, OtpType, Supabase, UserAttributes;

class CampusException implements Exception {
  const CampusException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

// A custom backend supplies its own URL and public key together.
const _hasOverride =
    bool.hasEnvironment('SUPABASE_URL') ||
    bool.hasEnvironment('SUPABASE_PUBLISHABLE_KEY');
const campusUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: _hasOverride ? '' : 'https://kcgpqvjckdcstddbyzft.supabase.co',
);
const campusKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: _hasOverride
      ? ''
      : 'sb_publishable_KA1lKiYnRpyRp86vzLQePQ_PJkE3af1',
);
bool campusInitialized = false;
SupabaseClient get campusClient => Supabase.instance.client;
GoTrueClient get campusAuth => campusClient.auth;

Future<void> initializeCampus() async {
  await Supabase.initialize(url: campusUrl, publishableKey: campusKey);
  campusInitialized = true;
}

Future<dynamic> campusAction(String name, Map<String, dynamic> data) async {
  try {
    final response = await campusClient.functions.invoke(
      'campus',
      body: {'action': name, 'data': data},
    );
    return response.data;
  } on FunctionException catch (error) {
    final details = error.details;
    throw CampusException(
      details is Map
          ? (details['code'] ?? 'unavailable').toString()
          : 'unavailable',
      details is Map
          ? (details['message'] ?? 'Please try again.').toString()
          : 'Could not reach CampConnect. Please retry.',
    );
  }
}

Map<String, dynamic> _decode(Map<String, dynamic> data) => data.map((
  key,
  value,
) {
  final date =
      key.endsWith('At') || key == 'timestamp' || key == 'applicationDeadline';
  return MapEntry(
    key,
    date && value is num
        ? DateTime.fromMillisecondsSinceEpoch(value.toInt())
        : value,
  );
});

class CampusRecord {
  const CampusRecord(this.id, this._data);
  final String id;
  final Map<String, dynamic>? _data;
  bool get exists => _data != null;
  Map<String, dynamic>? data() => _data;
  dynamic operator [](String key) => _data?[key];
}

class CampusRow extends CampusRecord {
  CampusRow(super.id, Map<String, dynamic> super.data);
  @override
  Map<String, dynamic> data() => super.data()!;
}

class CampusRows {
  const CampusRows(this.docs);
  final List<CampusRow> docs;
  int get size => docs.length;
}

// One shared set of private Broadcast subscriptions per session. Every update
// is re-read through Postgres RLS. The periodic read also recovers missed events.
class _Changes {
  final events = StreamController<String?>.broadcast();
  final channels = <RealtimeChannel>[];
  String? _uid;
  int listeners = 0;

  void attach() {
    listeners++;
    final user = campusAuth.currentUser;
    if (user == null || (_uid == user.id && channels.isNotEmpty)) return;
    _closeChannels();
    _uid = user.id;
    final topics = [
      'campus-user-${user.id}',
      if (user.appMetadata['admin'] == true)
        'campus-admin'
      else
        'campus-members',
    ];
    for (final topic in topics) {
      final channel = campusClient.channel(
        topic,
        opts: const RealtimeChannelConfig(private: true),
      );
      channels.add(channel);
      channel
          .onBroadcast(
            event: 'changed',
            callback: (payload) {
              final group = payload['collection'];
              if (_uid == user.id) events.add(group is String ? group : null);
            },
          )
          .subscribe((status, _) {
            if (status == RealtimeSubscribeStatus.subscribed &&
                _uid == user.id) {
              events.add(null);
            }
          });
    }
  }

  void detach() {
    if (--listeners == 0) _closeChannels();
  }

  void _closeChannels() {
    for (final channel in channels) {
      unawaited(campusClient.removeChannel(channel));
    }
    channels.clear();
    _uid = null;
  }
}

final _changes = _Changes();

// A cached snapshots() stream may be listened to again when a list item
// returns to the viewport. Each subscription owns its reads and cleanup.
Stream<T> _watch<T>(String collection, Future<T> Function() fetch) =>
    Stream<T>.multi((controller) {
      Timer? debounce;
      bool running = false, pending = false, closed = false;
      Future<void> refresh() async {
        if (running) {
          pending = true;
          return;
        }
        running = true;
        do {
          pending = false;
          try {
            final value = await fetch();
            if (!closed) controller.add(value);
          } catch (error, stack) {
            if (!closed) controller.addError(error, stack);
          }
        } while (pending && !closed);
        running = false;
      }

      _changes.attach();
      final subscription = _changes.events.stream.listen((group) {
        // A parent or account change can revoke access to child records.
        if (group != null &&
            group != 'accounts' &&
            group != collection &&
            !collection.startsWith('$group/')) {
          return;
        }
        debounce?.cancel();
        debounce = Timer(const Duration(milliseconds: 80), refresh);
      });
      final timer = Timer.periodic(
        const Duration(seconds: 60),
        (_) => refresh(),
      );
      controller.onCancel = () {
        closed = true;
        timer.cancel();
        debounce?.cancel();
        _changes.detach();
        return subscription.cancel();
      };
      unawaited(refresh());
    });

class CampusRef {
  const CampusRef(this.group, this.id);
  final String group, id;
  CampusQuery collection(String name) => CampusQuery('$group/$id/$name');
  Future<CampusRecord> get() async {
    final row = await campusClient
        .from('campus_records')
        .select('data')
        .eq('collection', group)
        .eq('id', id)
        .maybeSingle();
    return CampusRecord(
      id,
      row == null ? null : _decode(row['data'] as Map<String, dynamic>),
    );
  }

  Stream<CampusRecord> snapshots() => _watch(group, get);
}

typedef CampusFilter = ({
  String field,
  Object? equal,
  List<Object?>? oneOf,
  Object? contains,
});

class CampusQuery {
  const CampusQuery(
    this.group, {
    this.filters = const [],
    this.sort,
    this.descending = false,
    this.maxRows,
  });
  final String group;
  final List<CampusFilter> filters;
  final String? sort;
  final bool descending;
  final int? maxRows;
  CampusRef doc([String? id]) => CampusRef(group, id ?? _newId());
  CampusQuery where(
    String field, {
    Object? isEqualTo,
    List<Object?>? whereIn,
    Object? arrayContains,
  }) => CampusQuery(
    group,
    filters: [
      ...filters,
      (field: field, equal: isEqualTo, oneOf: whereIn, contains: arrayContains),
    ],
    sort: sort,
    descending: descending,
    maxRows: maxRows,
  );
  CampusQuery orderBy(String key, {bool descending = false}) => CampusQuery(
    group,
    filters: filters,
    sort: key,
    descending: descending,
    maxRows: maxRows,
  );
  CampusQuery limit(int max) => CampusQuery(
    group,
    filters: filters,
    sort: sort,
    descending: descending,
    maxRows: max,
  );

  PostgrestFilterBuilder<T> _filter<T>(PostgrestFilterBuilder<T> query) {
    query = query.eq('collection', group);
    for (final f in filters) {
      if (f.oneOf != null) {
        query = query.inFilter(
          'data->>${f.field}',
          f.oneOf!.whereType<Object>().toList(),
        );
      } else if (f.contains != null) {
        query = query.filter(
          'data->${f.field}',
          'cs',
          jsonEncode([f.contains]),
        );
      } else {
        query = query.eq('data->>${f.field}', f.equal.toString());
      }
    }
    return query;
  }

  Future<int> count() => _filter(campusClient.from('campus_records').count());
  Future<CampusRows> get() async {
    // Supabase caps a single response. A screen that requests a larger live
    // window (or the entire session history) still receives all of its pages.
    final rows = <CampusRow>[];
    const pageSize = 500;
    while (maxRows == null || rows.length < maxRows!) {
      final remaining = maxRows == null
          ? pageSize
          : (maxRows! - rows.length).clamp(0, pageSize);
      PostgrestTransformBuilder<PostgrestList> query = _filter(
        campusClient.from('campus_records').select('id,data'),
      );
      if (sort != null) {
        query = query.order('data->${sort!}', ascending: !descending);
      }
      final page = await query
          .order('id')
          .range(rows.length, rows.length + remaining - 1);
      rows.addAll(
        page.map(
          (r) => CampusRow(
            r['id'] as String,
            _decode(r['data'] as Map<String, dynamic>),
          ),
        ),
      );
      if (page.length < remaining) break;
    }
    return CampusRows(rows);
  }

  Stream<CampusRows> snapshots() => _watch(group, get);
}

final _random = Random.secure();
String _newId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

class CampusStore {
  const CampusStore();
  CampusQuery collection(String group) => CampusQuery(group);
  CampusRef doc(String path) {
    final i = path.lastIndexOf('/');
    return CampusRef(path.substring(0, i), path.substring(i + 1));
  }
}

const campusStore = CampusStore();
