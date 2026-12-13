part of 'store.dart';

extension DownloadRepository on LocalAccount {
  Future<List<DownloadItem>> inventory() async {
    final rows = await _transaction(
      (tx) => tx.query(
        'downloads',
        where: 'g=?',
        whereArgs: [generation],
        orderBy: 'updated DESC',
      ),
    );
    final items = <DownloadItem>[];
    for (final row in rows) {
      final resource = row['resource'] as String,
          version = row['version'] as String;
      final state = await inspectDownload(resource, version);
      items.add(
        DownloadItem(
          resource,
          version,
          row['filename'] as String,
          row['size'] as int,
          state,
        ),
      );
    }
    await verify();
    return items;
  }

  Future<Uint8List?> readVerifiedCopy(
    String resource,
    String version,
    String digest,
    int size,
  ) => _transaction((tx) async {
    final rows = await tx.query(
      'downloads',
      where: "g=? AND resource=? AND version=? AND state='available' AND digest=? AND size=?",
      whereArgs: [generation, resource, version, digest, size],
    );
    if (rows.isEmpty) return null;
    final bytes = await _database.media.read(generation, digest);
    if (bytes != null && bytes.length == size && checksum(bytes) == digest) {
      return bytes;
    }
    await tx.update(
      'downloads',
      {'state': 'missing', 'updated': nowMs},
      where: 'g=? AND resource=? AND version=?',
      whereArgs: [generation, resource, version],
    );
    return null;
  });

  Future<void> removeCopy(String resource, String version) async {
    await _transaction(
      (tx) => tx.delete(
        'downloads',
        where: 'g=? AND resource=? AND version=?',
        whereArgs: [generation, resource, version],
      ),
    );
    await _collectAfterCommit();
  }

  Future<void> download(
    String resource,
    String version,
    String filename,
    int size, {
    String? digest,
  }) => _transaction((tx) async {
    await tx.insert('downloads', {
      'g': generation,
      'resource': resource,
      'version': version,
      'filename': filename,
      'size': size,
      'digest': digest,
      'state': 'pending',
      'updated': nowMs,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });
  Future<String> inspectDownload(
    String resource,
    String version, {
    Uint8List? completed,
    bool revoked = false,
    bool failed = false,
  }) async {
    final result = await _transaction((tx) async {
      final args = [generation, resource, version];
      const where = 'g=? AND resource=? AND version=?';
      final row = (await tx.query(
        'downloads',
        where: where,
        whereArgs: args,
      )).single;
      var state = row['state'] as String;
      var digest = row['digest'] as String?;
      if (revoked || state == 'revoked') {
        state = 'revoked';
      } else if (failed) {
        state = 'failed';
      } else if (completed != null) {
        final hash = checksum(completed);
        if (completed.length != row['size'] ||
            (digest != null && hash != digest)) {
          state = 'failed';
        } else {
          digest = hash;
          await _database.media.put(generation, hash, completed);
          state = 'available';
        }
      } else if (state == 'available') {
        final bytes = await _database.media.read(generation, digest!);
        if (bytes == null ||
            bytes.length != row['size'] ||
            checksum(bytes) != digest) {
          state = 'missing';
        }
      }
      await tx.update(
        'downloads',
        {
          'state': state,
          'digest': digest,
          'updated': nowMs,
          if (completed != null && state == 'available') 'completed_ms': nowMs,
        },
        where: where,
        whereArgs: args,
      );
      return state;
    });
    if (revoked) await _collectAfterCommit();
    return result;
  }
}

class DownloadItem {
  const DownloadItem(
    this.resource,
    this.version,
    this.filename,
    this.bytes,
    this.state,
  );
  final String resource, version, filename, state;
  final int bytes;
}
