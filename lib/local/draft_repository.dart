part of 'store.dart';

extension DraftRepository on LocalAccount {
  Future<DraftData?> draft(String id) => _transaction((tx) async {
    final row = (await tx.query(
      'drafts',
      where: 'g=? AND id=?',
      whereArgs: [generation, id],
    )).firstOrNull;
    return row == null ? null : DraftData(row);
  });
  Future<List<DraftData>> drafts() => _transaction(
    (tx) async => (await tx.query(
      'drafts',
      where: 'g=?',
      whereArgs: [generation],
      orderBy: 'updated DESC',
    )).map(DraftData.new).toList(),
  );

  static const _postKeys = {
    'communityId',
    'title',
    'content',
    'categoryId',
    'categoryName',
    'expectedUpdate',
    'editPostId',
  };
  static const _projectKeys = {
    'title',
    'description',
    'skills',
    'roles',
    'category',
    'projectType','outcome','duration','categoryId','difficulty',
    'status',
    'capacity',
    'applicationDeadline',
    'githubUrl',
    'figmaUrl',
    'demoUrl',
  };
  static const _resourceKeys = {
    'title',
    'description',
    'academicSession',
    'selection',
    'category',
    'sharingConfirmed',
    'filename',
    'format',
    'size',
    'digest',
    'editId',
    'expectedRevision',
    'keepVersion',
  };
  Future<DraftData> save(
    String id,
    String kind,
    int revision,
    Fields fields,
    List<Uint8List>? photos,
  ) async {
    final keys = kind == 'post'
        ? _postKeys
        : kind == 'project'
        ? _projectKeys
        : kind == 'resource'
        ? _resourceKeys
        : kind == 'mentorship'
        ? {'mentorId','mentorName','categoryId','categoryName','subject','purpose','guidance'}
        : kind == 'directRequest' ? {'peerId','intro'}
        : kind == 'directMessage' ? {'id','content','replyTo','files','fileNames'}
        : kind == 'projectApplication' ? {'id','skills','preferredRole','experience','reason','portfolio','advertisedRoles','title'}
        : kind == 'projectLifecycle' ? {'id','revision','action'}
        : kind == 'projectDecision' ? {'id','revision','decision'}
        : kind == 'projectMembership' ? {'id','revision','memberId'}
        : kind == 'mentorshipDecision' ? {'id','revision','action','reason'} : null;
    if (keys == null ||
        fields.keys.any((k) => !keys.contains(k)) ||
        (photos?.length ?? 0) > ((kind.startsWith('direct') || kind.startsWith('mentorship') || kind.startsWith('project')) ? 0 : kind == 'resource' ? 1 : 5)) {
      throw ArgumentError('Unsupported draft fields');
    }
    final payload = jsonEncode(fields);
    final result = await _transaction((tx) async {
      final old = (await tx.query(
        'drafts',
        where: 'g=? AND id=?',
        whereArgs: [generation, id],
      )).firstOrNull;
      if ((old != null && old['kind'] != kind) ||
          (old?['revision'] ?? 0) != revision) {
        throw conflict;
      }
      final media = await tx.query(
        'draft_media',
        where: 'g=? AND draft=?',
        whereArgs: [generation, id],
        orderBy: 'slot',
      );
      final digests = photos?.map(checksum).toList();
      final sameMedia =
          digests == null ||
          jsonEncode(digests) ==
              jsonEncode(media.map((r) => r['digest']).toList());
      if (old != null && old['payload'] == payload && sameMedia) {
        return DraftData(old);
      }
      final op = (await tx.query(
        'operations',
        where: 'g=? AND draft=?',
        whereArgs: [generation, id],
      )).firstOrNull;
      if (op != null) {
        if (!['blocked', 'invalid'].contains(op['state'])) throw pending;
        await tx.delete('operations', where: 'id=?', whereArgs: [op['id']]);
      }
      final row = {
        'g': generation,
        'id': id,
        'kind': kind,
        'payload': payload,
        'revision': revision + 1,
        'updated': nowMs,
      };
      if (old == null) {
        await tx.insert('drafts', row);
      } else {
        await tx.update(
          'drafts',
          row,
          where: 'g=? AND id=?',
          whereArgs: [generation, id],
        );
      }
      if (!sameMedia && photos != null) {
        await tx.delete(
          'draft_media',
          where: 'g=? AND draft=?',
          whereArgs: [generation, id],
        );
        for (var i = 0; i < photos.length; i++) {
          if (photos[i].isEmpty ||
              photos[i].length >
                  (kind == 'resource' ? 10000000 : 5 * 1024 * 1024)) {
            throw const FormatException('Invalid draft attachment size');
          }
          await _database.media.put(generation, digests[i], photos[i]);
          await tx.insert('draft_media', {
            'g': generation,
            'draft': id,
            'slot': i,
            'digest': digests[i],
            'bytes': photos[i].length,
          });
        }
      }
      return DraftData(row);
    });
    // Garbage collection follows commit so a rolled-back reference always retains its bytes.
    return result;
  }

  Future<List<Uint8List?>> photos(String id) => _transaction((tx) async {
    final rows = await tx.query(
      'draft_media',
      where: 'g=? AND draft=?',
      whereArgs: [generation, id],
      orderBy: 'slot',
    );
    final result = <Uint8List?>[];
    for (final row in rows) {
      final bytes = await _database.media.read(
        generation,
        row['digest'] as String,
      );
      result.add(
        bytes != null &&
                bytes.length == row['bytes'] &&
                checksum(bytes) == row['digest']
            ? bytes
            : null,
      );
    }
    return result;
  });
  Future<void> discard(String id, int revision) async {
    await _transaction((tx) async {
      await tx.delete(
        'operations',
        where: 'g=? AND draft=?',
        whereArgs: [generation, id],
      );
      if (await tx.delete(
            'drafts',
            where: 'g=? AND id=? AND revision=?',
            whereArgs: [generation, id, revision],
          ) !=
          1) {
        throw conflict;
      }
    });
    await _collectAfterCommit();
  }
}
