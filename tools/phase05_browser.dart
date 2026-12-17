// Entry point for the loopback Chrome qualification harness.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:camp_connect_v2/local/platform_web.dart';
import 'package:camp_connect_v2/local/schema.dart';
import 'package:camp_connect_v2/local/store.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:web/web.dart' as web;

@JS('campProbe')
external set probe(JSFunction fn);
LocalDatabase? database;
LocalAccount? account;
Future<String> run(String action, String arg) async {
  try {
    if (action == 'legacy') {
      final (factory, path, _) = await localPlatform();
      final db = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, v) => migrateLocal(db, 0, v),
        ),
      );
      await db.close();
      return 'v1';
    }
    if (action == 'open') {
      final (factory, path, vault) = await localPlatform();
      database ??= await LocalDatabase.open(factory, path, vault);
      account = await database!.activate(arg, 1, 'test-session-$arg');
      return 'open';
    }
    final a = account!;
    switch (action) {
      case 'bookmark':
        await a.bookmark(arg, true);
        return 'saved';
      case 'list':
        return jsonEncode(await a.bookmarks());
      case 'draft':
        await a.save(
          'post',
          'post',
          int.parse(arg),
          {'content': 'Wednesday lab', 'communityId': 'test'},
          [
            Uint8List.fromList([4, 2]),
          ],
        );
        return 'saved';
      case 'read':
        final draft = await a.draft('post');
        final media = await a.photos('post');
        return '${draft?.revision}:${media.firstOrNull?.join(",")}';
      case 'directDrafts':
        await a.save('direct-request-peer', 'directRequest', 0,
            {'peerId': 'peer', 'intro': 'Compare our seminar notes?'}, null);
        await a.save('direct-pair', 'directMessage', 0,
            {'id': 'pair', 'content': 'Thursday at the library.', 'files': <String>[]}, null);
        return 'saved';
      case 'directDraftText':
        final request = await a.draft('direct-request-peer');
        final message = await a.draft('direct-pair');
        return [request?.fields['intro'] ?? '', message?.fields['content'] ?? ''].join('|');
      case 'projectApplicationDraft':
        await a.save('application-sample', 'projectApplication', 0, {
          'id': 'sample', 'skills': 'Mapping', 'preferredRole': 'Researcher',
          'experience': 'A field study', 'reason': 'Verify campus routes',
          'advertisedRoles': 'Researcher', 'title': 'Campus routes',
        }, null);
        return 'saved';
      case 'projectApplicationReason':
        return (await a.draft('application-sample'))?.fields['reason'] ?? 'absent';
      case 'mentorshipDraft':
        await a.save('request','mentorship',0,{'mentorId':'mentor','purpose':'Review my project'},null);
        return 'saved';
      case 'mentorshipPurpose':
        return (await a.draft('request'))?.fields['purpose'] ?? 'absent';
      case 'claim':
        final claim = await a.claim(
          (await a.draft('post'))!,
          (_) => {'content': 'Wednesday lab'},
        );
        return claim.id;
      case 'version':
        return (await database!.db.getVersion()).toString();
    }
    throw StateError('unknown action');
  } catch (e) {
    return 'error:${localFailure(e).issue.name}';
  }
}

void main() {
  probe = ((JSString action, JSString arg) => run(
    action.toDart,
    arg.toDart,
  ).then((s) => s.toJS).toJS).toJS;
  web.document.title = 'ready';
}
