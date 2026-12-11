part of 'store.dart';

extension OperationRepository on LocalAccount {
  Future<String?> operationState(String draft) => _transaction(
    (tx) async =>
        (await tx.query(
              'operations',
              columns: ['state'],
              where: 'g=? AND draft=?',
              whereArgs: [generation, draft],
            )).firstOrNull?['state']
            as String?,
  );
  Future<Claim> claim(
    DraftData draft,
    Fields Function(String) freeze, {
    bool lookupOnly = false,
  }) => _transaction((tx) async {
    final current = (await tx.query(
      'drafts',
      where: 'g=? AND id=?',
      whereArgs: [generation, draft.id],
    )).firstOrNull;
    if (current?['revision'] != draft.revision) throw conflict;
    final old = (await tx.query(
      'operations',
      where: 'g=? AND draft=?',
      whereArgs: [generation, draft.id],
    )).firstOrNull;
    if (old != null &&
        old['lease'] != null &&
        (old['until_ms'] as int) > nowMs) {
      throw const LocalFailure(
        LocalIssue.pending,
        'Another submission is running. Try again shortly.',
      );
    }
    if (old != null && ['invalid', 'blocked'].contains(old['state'])) {
      throw const LocalFailure(
        LocalIssue.pending,
        'Review and change the rejected submission before retrying.',
      );
    }
    if (lookupOnly && old == null) {
      throw const LocalFailure(LocalIssue.missing, 'No pending submission.');
    }
    final id = old?['id'] as String? ?? newId(), lease = newId();
    final payload = old == null
        ? freeze(id)
        : jsonDecode(old['payload'] as String) as Fields;
    final attempts = old?['attempts'] as int? ?? 0;
    final row = {
      'lease': lease,
      'until_ms': nowMs + 120000,
      'attempts': attempts + (lookupOnly ? 0 : 1),
      'updated': nowMs,
      'state': 'submitting',
    };
    if (old == null) {
      await tx.insert('operations', {
        ...row,
        'g': generation,
        'draft': draft.id,
        'id': id,
        'revision': draft.revision,
        'created': nowMs,
        'payload': jsonEncode(payload),
      });
    } else {
      await tx.update(
        'operations',
        row,
        where: 'g=? AND id=?',
        whereArgs: [generation, id],
      );
    }
    return Claim(id, lease, payload, attempts >= 5);
  });
  Future<void> finish(Claim claim, String state, {String? result}) async {
    await _transaction((tx) async {
      final args = [generation, claim.id, claim.lease];
      const where = 'g=? AND id=? AND lease=?';
      final op = (await tx.query(
        'operations',
        where: where,
        whereArgs: args,
      )).firstOrNull;
      if (op == null) throw fenced;
      await tx.update(
        'operations',
        {
          'state': state,
          'result': result,
          'lease': null,
          'until_ms': null,
          'updated': nowMs,
        },
        where: where,
        whereArgs: args,
      );
      if (state == 'confirmed') {
        await tx.update(
          'operations',
          {'draft': null, 'payload': '{}'},
          where: 'id=?',
          whereArgs: [claim.id],
        );
        await tx.delete(
          'drafts',
          where: 'g=? AND id=? AND revision=?',
          whereArgs: [generation, op['draft'], op['revision']],
        );
      }
    });
    if (state == 'confirmed') await _collectAfterCommit();
  }
}
