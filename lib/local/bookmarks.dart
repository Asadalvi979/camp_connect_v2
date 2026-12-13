import '../backend/campus_backend.dart';
import 'session.dart';
import 'store.dart';

Future<List<Fields>> visibleBookmarks(
  LocalAccount account, {
  int offset = 0,
  int limit = 30,
}) async {
  final ids = (await account.bookmarks()).skip(offset).take(limit);
  final rows = await Future.wait(
    ids.map((id) async {
      final row = await campusStore.collection('resources').doc(id).get();
      final data = row.data();
      return ['Published','Under Review'].contains(data?['status'])
          ? <String, dynamic>{...data!, 'id': id}
          : <String, dynamic>{'id': id, 'unavailable': true};
    }),
  );
  await account.verify();
  return rows;
}

Future<void> importBookmarks(LocalAccount account) async {
  String? cursor;
  do {
    if (!identical(account, DeviceSession.current)) throw fenced;
    final page = await campusAction('listSavedResources', {'cursor': cursor});
    for (final item in page['resources']) {
      if (item['unavailable'] != true) await account.bookmark(item['id'], true);
    }
    cursor = page['cursor'];
  } while (cursor != null);
}
