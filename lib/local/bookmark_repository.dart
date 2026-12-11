part of 'store.dart';

extension BookmarkRepository on LocalAccount {
  Future<List<String>> bookmarks() => _transaction(
    (tx) async => (await tx.query(
      'bookmarks',
      where: 'g=?',
      whereArgs: [generation],
      orderBy: 'saved DESC, resource',
    )).map((r) => r['resource'] as String).toList(),
  );
  Future<void> bookmark(String resource, bool saved) =>
      _transaction((tx) async {
        if (saved) {
          await tx.insert('bookmarks', {
            'g': generation,
            'resource': resource,
            'saved': nowMs,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        } else {
          await tx.delete(
            'bookmarks',
            where: 'g=? AND resource=?',
            whereArgs: [generation, resource],
          );
        }
      });
}
