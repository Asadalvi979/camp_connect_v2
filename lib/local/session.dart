import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../backend/campus_backend.dart';
import '../backend/session_identity.dart';
import 'platform.dart';
import 'store.dart';

class DeviceSession {
  static LocalAccount? _account;
  static Future<LocalDatabase>? _opening;
  static String? _bound;
  static String? problem;
  static String? get session {
    final token = campusAuth.currentSession?.accessToken;
    if (token == null) return null;
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    );
    final sid = claims['session_id'];
    return sid is String ? sha256.convert(utf8.encode(sid)).toString() : null;
  }

  static LocalAccount get current {
    final a = _account;
    if (a == null) {
      throw LocalFailure(
        LocalIssue.unavailable,
        problem ?? 'Device storage is unavailable.',
      );
    }
    if (!a.active || campusAuth.currentUser?.id != a.uid || session != _bound) {
      throw fenced;
    }
    return a;
  }

  static Future<LocalDatabase> _open() async {
    final (factory, path, vault) = await localPlatform();
    return LocalDatabase.open(factory, path, vault);
  }

  static Future<LocalDatabase> _database() async {
    try {
      return await (_opening ??= _open());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  static Future<void> observe(
    String uid,
    String? sid,
    Map<String, dynamic>? data,
  ) async {
    if (sid == null || campusAuth.currentUser?.id != uid || session != sid) {
      return;
    }
    final identity = SessionIdentity.fromAccount(data);
    if (identity.access != AccountAccess.member ||
        data?['identityEpoch'] is! int) {
      _account?.active = false;
      _account = null;
      _bound = sid;
      try {
        final db = await _database();
        if (session == sid && _bound == sid) await db.revoke(uid, sid);
      } catch (e) {
        problem = localFailure(e).message;
      }
      return;
    }
    if (_bound == sid &&
        _account?.epoch == identity.epoch &&
        _account?.role == identity.role?.label &&
        _account?.active == true) {
      return;
    }
    _account?.active = false;
    _account = null;
    _bound = sid;
    try {
      final db = await _database();
      if (session != sid || _bound != sid) return;
      final account = await db.activate(
        uid,
        identity.epoch,
        sid,
        role: identity.role!.label,
      );
      if (session != sid || _bound != sid) {
        account.active = false;
        return;
      }
      _account = account;
      problem = null;
    } catch (e) {
      problem = localFailure(e).message;
    }
  }

  static Future<void> logout(String? sid) async {
    if (sid == null) return;
    if (_bound == sid) {
      _account?.active = false;
      _account = null;
      _bound = null;
    }
    await (await _database()).logoutSession(sid);
  }
}
