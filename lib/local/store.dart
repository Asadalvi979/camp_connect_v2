import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:uuid/uuid.dart';

import 'media.dart';
import 'schema.dart';

part 'draft_repository.dart';

part 'bookmark_repository.dart';

part 'download_repository.dart';

part 'operation_repository.dart';

typedef Fields = Map<String, dynamic>;
typedef LocalRow = Map<String, Object?>;
int get nowMs => DateTime.now().millisecondsSinceEpoch;
String newId() => const Uuid().v4();
String checksum(Uint8List bytes) => sha256.convert(bytes).toString();

enum LocalIssue {
  unavailable,
  capacity,
  corrupt,
  fenced,
  conflict,
  pending,
  missing,
  limit,
}

class LocalFailure implements Exception {
  const LocalFailure(this.issue, this.message);
  final LocalIssue issue;
  final String message;
  @override
  String toString() => message;
}

LocalFailure localFailure(Object e) {
  if (e is LocalFailure) return e;
  final message = e.toString().toLowerCase();
  if ([
    'quota',
    'disk is full',
    'no space',
    'database_full',
    'sqlite_full',
    'errno = 28',
  ].any(message.contains)) {
    return const LocalFailure(
      LocalIssue.capacity,
      'Device storage is full. Free space and save again.',
    );
  }
  if ([
    'malformed',
    'not a database',
    'downgrade',
    'corrupt',
  ].any(message.contains)) {
    return const LocalFailure(
      LocalIssue.corrupt,
      'Local database needs recovery. Existing data has been preserved.',
    );
  }
  return const LocalFailure(
    LocalIssue.unavailable,
    'Device storage is unavailable. Changes cannot be saved locally.',
  );
}

const fenced = LocalFailure(
  LocalIssue.fenced,
  'This account session changed. Reopen the form.',
);
const conflict = LocalFailure(
  LocalIssue.conflict,
  'A newer draft exists. Close and reopen to load its changes.',
);
const pending = LocalFailure(
  LocalIssue.pending,
  'A submission is awaiting confirmation. Retry the saved submission before changing it.',
);

class LocalDatabase {
  LocalDatabase._(this.db, this.media);
  final Database db;
  final MediaVault media;
  static Future<LocalDatabase> open(
    DatabaseFactory factory,
    String path,
    MediaVault vault,
  ) async {
    Database? db;
    try {
      db = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: (d) => d.execute('PRAGMA foreign_keys=ON'),
          onDowngrade: (_, _, _) => throw const LocalFailure(
            LocalIssue.corrupt,
            'This database requires a newer CampConnect version.',
          ),
          onCreate: (d, v) => migrateLocal(d, 0, v),
          onUpgrade: migrateLocal,
        ),
      );
      if ((await db.rawQuery('PRAGMA quick_check')).first.values.first !=
          'ok') {
        throw const LocalFailure(
          LocalIssue.corrupt,
          'Local database needs recovery.',
        );
      }
      final local = LocalDatabase._(db, vault);
      await local.cleanup();
      return local;
    } catch (e) {
      await db?.close();
      throw localFailure(e);
    }
  }

  Future<void> _retire(
    Transaction tx,
    LocalRow row, {
    required bool retireSession,
  }) async {
    await tx.insert('cleanup', {'generation': row['generation']});
    if (retireSession) {
      await tx.insert('retired', {
        'session': row['session'],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await tx.delete(
      'owners',
      where: 'generation=?',
      whereArgs: [row['generation']],
    );
  }

  Future<void> cleanup() => db.transaction((tx) async {
    for (final row in await tx.query('cleanup')) {
      final generation = row['generation'] as String;
      await media.sweep(generation, {});
      await tx.delete(
        'cleanup',
        where: 'generation=?',
        whereArgs: [generation],
      );
    }
  });

  Future<LocalAccount> activate(
    String uid,
    int epoch,
    String session, {
    String role = 'Student',
  }) async {
    if (uid.isEmpty ||
        session.isEmpty ||
        epoch < 0 ||
        !['Student', 'Alumni'].contains(role)) {
      throw fenced;
    }
    final generation = await db.transaction((tx) async {
      if ((await tx.query(
        'retired',
        where: 'session=?',
        whereArgs: [session],
      )).isNotEmpty) {
        throw fenced;
      }
      final old = (await tx.query('owners')).firstOrNull;
      if (old != null) {
        if (old['uid'] == uid && old['session'] == session) {
          if ((old['epoch'] as int) > epoch) throw fenced;
          if (old['epoch'] == epoch) {
            if (old['role'] != role) {
              await _retire(tx,old,retireSession:true);
              return null;
            }
            return old['generation'] as String;
          }
        }
        await _retire(tx, old, retireSession: old['session'] != session);
      }
      final generation = newId();
      await tx.insert('owners', {
        'slot': 1,
        'uid': uid,
        'role': role,
        'epoch': epoch,
        'generation': generation,
        'session': session,
      });
      return generation;
    });
    await cleanup();
    if(generation==null)throw fenced;
    final account = LocalAccount._(this, uid, epoch, generation, role);
    await account.sweep();
    return account;
  }

  Future<void> revoke(String uid, String session) async {
    await db.transaction((tx) async {
      if ((await tx.query(
        'retired',
        where: 'session=?',
        whereArgs: [session],
      )).isNotEmpty) {
        return;
      }
      final row = (await tx.query('owners')).firstOrNull;
      if (row != null) await _retire(tx, row, retireSession: true);
    });
    await cleanup();
  }

  Future<void> logoutSession(String session) async {
    await db.transaction((tx) async {
      final row = (await tx.query(
        'owners',
        where: 'session=?',
        whereArgs: [session],
      )).firstOrNull;
      if (row != null) await _retire(tx, row, retireSession: false);
      await tx.insert('retired', {
        'session': session,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    });
    await cleanup();
  }
}

class DraftData {
  DraftData(LocalRow row)
    : id = row['id'] as String,
      kind = row['kind'] as String,
      revision = row['revision'] as int,
      updated = row['updated'] as int,
      fields = jsonDecode(row['payload'] as String) as Fields;
  final String id, kind;
  final int revision, updated;
  final Fields fields;
}

class Claim {
  Claim(this.id, this.lease, this.payload, this.reconcileOnly);
  final String id, lease;
  final Fields payload;
  final bool reconcileOnly;
}

class LocalAccount {
  LocalAccount._(
    this._database,
    this.uid,
    this.epoch,
    this.generation,
    this.role,
  );
  final LocalDatabase _database;
  final String uid, generation, role;
  final int epoch;
  bool active = true;
  Future<T> _transaction<T>(Future<T> Function(Transaction) action) async {
    if (!active) throw fenced;
    try {
      return await _database.db.transaction((tx) async {
        if (!active ||
            (await tx.query(
              'owners',
              columns: ['slot'],
              where: 'uid=? AND epoch=? AND generation=?',
              whereArgs: [uid, epoch, generation],
            )).isEmpty) {
          throw fenced;
        }
        final result = await action(tx);
        if (!active) throw fenced;
        return result;
      });
    } catch (e) {
      throw localFailure(e);
    }
  }

  Future<void> verify() => _transaction((_) async {});
  Future<void> _sweep(Transaction tx) async {
    final refs = await tx.rawQuery(
      'SELECT digest FROM draft_media WHERE g=? UNION SELECT digest FROM downloads WHERE g=? AND state IN (\'available\',\'pending\')',
      [generation, generation],
    );
    await _database.media.sweep(
      generation,
      refs.map((r) => r['digest']).whereType<String>().toSet(),
    );
  }

  Future<void> sweep() => _transaction(_sweep);

  Future<void> _collectAfterCommit() async {
    // All stored references already reflect the committed outcome. Activation
    // repeats collection if the filesystem or cache temporarily refuses it.
    try {
      await sweep();
    } on LocalFailure {
      return;
    }
  }
}
