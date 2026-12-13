import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'campus_environment.dart';
import 'authorized_refresh.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:supabase_flutter/supabase_flutter.dart';

export 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthException, OtpType, Supabase, UserAttributes;

class CampusException implements Exception {
  const CampusException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

bool campusInitialized = false;
SupabaseClient get campusClient => Supabase.instance.client;
GoTrueClient get campusAuth => campusClient.auth;

Future<void> initializeCampus(CampusEnvironment environment) async {
  final problem = environment.problem();
  if (problem != null) throw FormatException(problem);
  await Supabase.initialize(
    url: environment.url,
    publishableKey: environment.key,
  );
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
    if (error.status == 0 || error.status >= 500) {
      throw const CampusException('unavailable', 'Campus services are temporarily unavailable.');
    }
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

/// Reauthenticate with the same Supabase Auth instance without replacing the
/// Flutter session or invalidating the device's account-owned work in progress.
Future<void> changeCampusPassword(String current, String replacement) async {
  final user = campusAuth.currentUser;
  if (user?.email == null) {
    throw const CampusException('expired', 'Sign in again.');
  }
  const environment = CampusEnvironment.fromBuild();
  final proof = SupabaseClient(
    environment.url,
    environment.key,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  try {
    final result = await proof.auth.signInWithPassword(
      email: user!.email!,
      password: current,
    );
    if (result.user?.id != user.id || campusAuth.currentUser?.id != user.id) {
      throw const CampusException(
        'expired',
        'The account has changed. Sign in again.',
      );
    }
    await proof.auth.updateUser(
      UserAttributes(currentPassword: current, password: replacement),
    );
  } finally {
    try {
      if (proof.auth.currentSession != null) {
        await proof.auth.signOut(scope: SignOutScope.local);
      }
    } finally {
      await proof.dispose();
    }
  }
}

Future<Uint8List> loadIdentityFile(String path) async {
  final result = await campusAction('readIdentityFile', {'path': path});
  return base64Decode(result['content'] as String);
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

enum CommunityConnection { connecting, live, reconnecting }

/// The personal channel is available to the signed-in user. The legacy role
/// channels have different permissions, so their status cannot report its health.
class _Changes with WidgetsBindingObserver {
  final events = StreamController<String?>.broadcast(sync: true);
  final connection = ValueNotifier(CommunityConnection.connecting);
  final channels = <RealtimeChannel>[];
  StreamSubscription<AuthState>? auth;
  Timer? fallback;
  String? bound;
  int listeners = 0, generation = 0;
  bool foreground = true;

  String? get session {
    final current = campusAuth.currentSession;
    if (current == null) return null;
    final claims = jsonDecode(
      utf8.decode(
        base64Url.decode(
          base64Url.normalize(current.accessToken.split('.')[1]),
        ),
      ),
    );
    return '${current.user.id}:${claims['session_id']}';
  }

  void attach() {
    if (++listeners != 1) return;
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    foreground = state == null || state == AppLifecycleState.resumed;
    bind();
    auth = campusAuth.onAuthStateChange.listen((event) {
      if (bound != session) {
        bind();
        invalidate();
      } else if (event.event == AuthChangeEvent.tokenRefreshed) {
        invalidate();
      }
    });
    scheduleFallback();
  }

  void invalidate() => events.add(null);

  void scheduleFallback() {
    fallback?.cancel();
    if (foreground && listeners > 0) {
      fallback = Timer.periodic(
        const Duration(seconds: 60),
        (_) => invalidate(),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == foreground) return;
    foreground = resumed;
    scheduleFallback();
    if (resumed) invalidate();
  }

  void bind() {
    closeChannels();
    final user = campusAuth.currentUser;
    bound = session;
    if (user == null) return;
    final ticket = generation;
    final personal = 'campus-user-${user.id}';
    for (final topic in [personal, 'campus-admin', 'campus-members']) {
      final ch = campusClient.channel(
        topic,
        opts: const RealtimeChannelConfig(private: true),
      );
      channels.add(ch);
      ch
          .onBroadcast(
            event: 'changed',
            callback: (payload) {
              if (ticket != generation || session != bound) return;
              final group = payload['collection'];
              events.add(group is String ? group : null);
            },
          )
          .subscribe((status, _) {
            if (ticket != generation || session != bound) return;
            if (topic == personal) {
              awaitingJoin = null;
              final next = status == RealtimeSubscribeStatus.subscribed
                  ? CommunityConnection.live
                  : CommunityConnection.reconnecting;
              if (connection.value != next) {
                connection.value = next;
                invalidate();
              }
            } else if (status == RealtimeSubscribeStatus.subscribed) {
              invalidate();
            }
          });
    }
  }

  void detach() {
    if (--listeners != 0) return;
    WidgetsBinding.instance.removeObserver(this);
    fallback?.cancel();
    unawaited(auth?.cancel());
    auth = null;
    closeChannels();
  }

  void closeChannels() {
    generation++;
    bound = null;
    // A new widget may attach while its predecessor is being disposed.
    // Schedule the visible status update outside that build.
    final ticket = generation;
    scheduleMicrotask(() {
      if (ticket == generation && awaitingJoin == ticket) {
        connection.value = CommunityConnection.connecting;
      }
    });
    awaitingJoin = ticket;
    for (final ch in channels) {
      unawaited(campusClient.removeChannel(ch));
    }
    channels.clear();
  }

  int? awaitingJoin;
}

final _changes = _Changes();
ValueListenable<CommunityConnection> get communityConnection =>
    _changes.connection;
void refreshCampusData() => _changes.invalidate();
String? get campusReadSession => _changes.session;

Stream<void> communityAccessChanges([String? collection]) {
  return Stream<void>.multi((sink) {
    _changes.attach();
    final sub = _changes.events.stream.listen((group) {
      if (group == null ||
          collection == null ||
          group == 'accounts' ||
          group == collection ||
          collection.startsWith('$group/')) {
        sink.addSync(null);
      }
    });
    sink.onCancel = () {
      _changes.detach();
      return sub.cancel();
    };
  });
}

Stream<T> _watch<T>(String collection, Future<T> Function() fetch) =>
    authorizedSnapshots(
      read: fetch,
      changes: communityAccessChanges(collection),
      session: () => campusReadSession ?? 'signed-out',
    );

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
    final discussion = RegExp(r'^communities/[^/]+/posts(?:/[^/]+/comments)?$')
        .hasMatch(group);
    final fields = discussion ? 'id,data,campus_discussion_counts' : 'id,data';
    const pageSize = 500;
    while (maxRows == null || rows.length < maxRows!) {
      final remaining = maxRows == null
          ? pageSize
          : (maxRows! - rows.length).clamp(0, pageSize);
      PostgrestTransformBuilder<PostgrestList> query = _filter(
        campusClient.from('campus_records').select(fields),
      );
      if (sort != null) {
        query = query.order('data->${sort!}', ascending: !descending);
      }
      final page = await query
          .order('id')
          .range(rows.length, rows.length + remaining - 1);
      rows.addAll(
        page.map(
          (r) => CampusRow(r['id'] as String, {
            ..._decode(r['data'] as Map<String, dynamic>),
            if (r['campus_discussion_counts']
                case final Map<String, dynamic> counts)
              ...counts,
          }),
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
