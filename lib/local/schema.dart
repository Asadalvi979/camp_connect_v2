import 'package:sqflite_common/sqlite_api.dart';

const schemaVersion = 6;
Future<void> migrateLocal(Database db, int old, int next) async {
  if (old < 1) {
    for (final sql in [
      'CREATE TABLE local_schema(version INTEGER PRIMARY KEY, completed_ms INTEGER NOT NULL)',
      'CREATE TABLE owners(slot INTEGER PRIMARY KEY CHECK(slot=1),uid TEXT NOT NULL,epoch INTEGER NOT NULL, generation TEXT UNIQUE NOT NULL,session TEXT NOT NULL)',
      'CREATE TABLE cleanup(generation TEXT PRIMARY KEY NOT NULL)',
      'CREATE TABLE retired(session TEXT PRIMARY KEY NOT NULL)',
      '''CREATE TABLE drafts(g TEXT NOT NULL REFERENCES owners(generation) ON DELETE CASCADE,
        id TEXT NOT NULL,kind TEXT NOT NULL CHECK(kind IN ('post','project')),payload TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK(revision>0),updated INTEGER NOT NULL, PRIMARY KEY(g,id))''',
      '''CREATE TABLE draft_media(g TEXT NOT NULL,draft TEXT NOT NULL,slot INTEGER NOT NULL CHECK(slot>=0),
        digest TEXT NOT NULL,bytes INTEGER NOT NULL CHECK(bytes>0),PRIMARY KEY(g,draft,slot),
        FOREIGN KEY(g,draft) REFERENCES drafts(g,id) ON DELETE CASCADE)''',
      '''CREATE TABLE bookmarks(g TEXT NOT NULL REFERENCES owners(generation) ON DELETE CASCADE,
        resource TEXT NOT NULL,saved INTEGER NOT NULL,PRIMARY KEY(g,resource))''',
      'CREATE INDEX recent_bookmarks ON bookmarks(g,saved,resource)',
    ]) {
      await db.execute(sql);
    }
    await db.insert('local_schema', {
      'version': 1,
      'completed_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }
  if (old < 2 && next >= 2) {
    for (final sql in [
      "ALTER TABLE owners ADD COLUMN role TEXT NOT NULL DEFAULT 'Student' CHECK(role IN ('Student','Alumni'))",
      '''CREATE TABLE downloads(g TEXT NOT NULL REFERENCES owners(generation) ON DELETE CASCADE,
      resource TEXT NOT NULL,version TEXT NOT NULL,filename TEXT NOT NULL,digest TEXT,size INTEGER NOT NULL CHECK(size>=0),
      state TEXT NOT NULL CHECK(state IN ('pending','failed','missing','available','revoked')),completed_ms INTEGER,updated INTEGER NOT NULL,
      PRIMARY KEY(g,resource,version))''',
      '''CREATE TABLE operations(g TEXT NOT NULL REFERENCES owners(generation) ON DELETE CASCADE,draft TEXT,id TEXT PRIMARY KEY NOT NULL,revision INTEGER NOT NULL,
      payload TEXT NOT NULL,created INTEGER NOT NULL,updated INTEGER NOT NULL,attempts INTEGER NOT NULL DEFAULT 0,
      state TEXT NOT NULL CHECK(state IN ('submitting','retry','blocked','invalid','confirmed')),
      lease TEXT,until_ms INTEGER,result TEXT,UNIQUE(g,draft))''',
      'CREATE INDEX recent_drafts ON drafts(g,updated,id)',
    ]) {
      await db.execute(sql);
    }
    await db.insert('local_schema', {
      'version': 2,
      'completed_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }
  for (final version in [3, 4, 5, 6]) {
    if (old >= version || next < version) continue;
    final previousKinds = version == 3 ? "'post','project','resource'" : "'post','project','resource','mentorship','mentorshipDecision'";

    final projectKinds = version >= 5 ? "$previousKinds,'projectApplication','projectLifecycle','projectDecision','projectMembership'" : previousKinds;
    final kinds = version >= 6 ? "$projectKinds,'directMessage','directRequest'" : projectKinds;
    for (final sql in [
      '''CREATE TABLE drafts_v3(g TEXT NOT NULL REFERENCES owners(generation) ON DELETE CASCADE,
        id TEXT NOT NULL,kind TEXT NOT NULL CHECK(kind IN ($kinds)),payload TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK(revision>0),updated INTEGER NOT NULL,PRIMARY KEY(g,id))''',
      'INSERT INTO drafts_v3 SELECT * FROM drafts',
      '''CREATE TABLE media_v3(g TEXT NOT NULL,draft TEXT NOT NULL,slot INTEGER NOT NULL CHECK(slot>=0),
        digest TEXT NOT NULL,bytes INTEGER NOT NULL CHECK(bytes>0),PRIMARY KEY(g,draft,slot),
        FOREIGN KEY(g,draft) REFERENCES drafts_v3(g,id) ON DELETE CASCADE)''',
      'INSERT INTO media_v3 SELECT * FROM draft_media',
      'DROP TABLE draft_media',
      'DROP TABLE drafts',
      'ALTER TABLE drafts_v3 RENAME TO drafts',
      'ALTER TABLE media_v3 RENAME TO draft_media',
      'CREATE INDEX recent_drafts ON drafts(g,updated,id)',
    ]) {
      await db.execute(sql);
    }
    await db.insert('local_schema', {
      'version': version,
      'completed_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }
}
