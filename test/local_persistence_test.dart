import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camp_connect_v2/backend/campus_backend.dart';
import 'package:camp_connect_v2/local/draft_editor.dart';
import 'package:camp_connect_v2/features/academic_document.dart';
import 'package:camp_connect_v2/local/platform_native.dart';
import 'package:camp_connect_v2/local/schema.dart';
import 'package:camp_connect_v2/local/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FaultVault extends FileVault {
  FaultVault(super.path);
  bool full = false, cleanupFails = false;
  @override
  Future<void> put(String generation, String digest, Uint8List bytes) async {
    if (full) throw const FileSystemException('No space left');
    await super.put(generation, digest, bytes);
  }

  @override
  Future<void> sweep(String generation, Set<String> keep) async {
    if (cleanupFails) throw const FileSystemException('Media unavailable');
    await super.sweep(generation, keep);
  }
}

void main() {
  late Directory root;
  late FaultVault vault;
  late String path;
  late LocalDatabase db;
  late LocalAccount a;
  final photo = Uint8List.fromList([1, 2, 3]),
      second = Uint8List.fromList([11, 12]);
  final post = {
    'title': 'Peer review',
    'content': 'Wednesday in the software lab',
    'communityId': 'software',
  };
  final project = {
    'title': 'Timetable planner',
    'description': 'Find a shared study slot',
    'skills': 'Flutter, SQL',
    'roles': 'Engineer',
    'capacity': 4,
    'status': 'Open',
    'category': 'Mobile App',
    'projectType': 'Semester',
    'githubUrl': 'https://example.test/plan',
    'demoUrl': '',
    'figmaUrl': '',
    'applicationDeadline': '2027-05-01T12:00:00.000Z',
  };
  setUp(() async {
    root = await Directory.systemTemp.createTemp('camp05-sqlite-');
    path = '${root.path}/device.db';
    vault = FaultVault('${root.path}/media');
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
  });
  tearDown(() async {
    await db.db.close();
    await root.delete(recursive: true);
  });
  test('F08 and lifecycle decisions recover the original frozen receipt', () async {
    for (final (kind,fields) in [
      ('mentorship',<String,dynamic>{'mentorId':'mentor','categoryId':'topic','subject':'Internships','purpose':'Private purpose','guidance':'Portfolio feedback'}),
      ('mentorshipDecision',<String,dynamic>{'id':'request','revision':1,'action':'accept'}),
    ]) {
      String? committed;
      var writes=0;
      Future<dynamic> transport(String command,Fields env) async {
        expect(env['owner'],'A');
        if(command=='resolveDraft') return {'confirmed':committed!=null,if(committed!=null)'id':'result'};
        expect(env['payload'],fields);
        committed=env['operation'];
        writes++;
        throw const CampusException('unavailable','Uncertain acknowledgement');
      }
      final editor=await DraftEditor.restore(a,kind,kind,transport,(){});
      editor.change(fields);
      await editor.submit((_)=>fields);
      expect(writes,1);
      expect(committed,isNotNull);
      expect(await a.draft(kind),isNull);
      editor.dispose();
    }
    await a.save('mine','mentorship',0,{'purpose':'Private purpose'},null);
    final other=await db.activate('B',1,'other-session');
    expect(await other.drafts(),isEmpty);
    await expectLater(a.draft('mine'),throwsA(isA<LocalFailure>()));
  });
  test(
    'versioned schema enables foreign keys and rejects duplicate records',
    () async {
      expect(await db.db.getVersion(), schemaVersion);
      expect(
        (await db.db.rawQuery('PRAGMA foreign_keys')).single.values.single,
        1,
      );
      // FR-059 adds the v6 unsent direct-message draft alongside v5 project drafts.
      final migrations = await db.db.query('local_schema', orderBy: 'version');
      expect(migrations.map((row) => row['version']), [1, 2, 3, 4, 5, 6]);
      await a.bookmark('r', true);
      await expectLater(
        db.db.insert('bookmarks', {
          'g': a.generation,
          'resource': 'r',
          'saved': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
      await expectLater(
        db.db.insert('bookmarks', {
          'g': 'invalid',
          'resource': 'r',
          'saved': 1,
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(await a.bookmarks(), ['r']);
    },
  );
  test('migrate a populated v1 file and preserve a recoverable incompatible version', () async {
    final oldPath = '${root.path}/old.db';
    final old = await databaseFactoryFfi.openDatabase(
      oldPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, v) => migrateLocal(d, 0, v),
      ),
    );
    await old.insert('owners', {
      'slot': 1,
      'uid': 'A',
      'epoch': 4,
      'session': 'sessionA',
      'generation': a.generation,
    });
    await old.insert('drafts', {
      'g': a.generation,
      'id': 'post',
      'kind': 'post',
      'payload': '{"title":"Legacy"}',
      'revision': 2,
      'updated': 100,
    });
    await old.close();
    final upgrade = await LocalDatabase.open(
      databaseFactoryFfi,
      oldPath,
      vault,
    );
    expect(
      (await (await upgrade.activate('A', 4, 'sessionA')).draft('post'))
          ?.fields['title'],
      'Legacy',
    );
    await upgrade.db.setVersion(9);
    await upgrade.db.close();
    await expectLater(
      LocalDatabase.open(databaseFactoryFfi, oldPath, vault),
      throwsA(isA<LocalFailure>()),
    );
    final intact = await databaseFactoryFfi.openDatabase(oldPath);
    expect(await intact.getVersion(), 9);
    expect(await intact.query('drafts'), hasLength(1));
    await intact.close();
  });
  test('corrupt file remains recoverable for operator inspection', () async {
    final file = File('${root.path}/corrupt.db');
    final bytes = List.filled(4096, 65);
    await file.writeAsBytes(bytes);
    await expectLater(
      LocalDatabase.open(databaseFactoryFfi, file.path, vault),
      throwsA(isA<LocalFailure>()),
    );
    expect(await file.readAsBytes(), bytes);
  });
  test(
    'both structured forms, ordered images and revision survive restart',
    () async {
      final first = await a.save('post', 'post', 0, post, [photo, second]);
      await a.save('post', 'post', first.revision, post, [second, photo]);
      await a.save('project', 'project', 0, project, null);
      await a.bookmark('r', true);
      await db.db.close();
      db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
      a = await db.activate('A', 4, 'sessionA');
      expect((await a.draft('project'))!.fields, project);
      expect((await a.draft('post'))!.fields, post);
      expect((await a.draft('post'))!.revision, 2);
      expect(await a.photos('post'), [second, photo]);
      expect(await a.bookmarks(), ['r']);
    },
  );
  test('resource delivery returning after an account switch leaves the new inventory empty', () async {
    var current = a;
    final entered = Completer<void>(), result = Completer<Uint8List>();
    final read = retrieveAcademicDocument('guide', {
      'version':'first','format':'pdf','title':'Guide','bytes':photo.length,'sha256':checksum(photo),
    }, 'download', true, () => current, (name, args) async {
      expect(name, 'academicDelivery');
      entered.complete();
      return result.future;
    });
    await entered.future;
    current = await db.activate('B', 1, 'secondSession');
    result.complete(photo);
    await expectLater(read, throwsA(fenced));
    expect(await current.inventory(), isEmpty);
  });
  test('unconfirmed resource reopens after restart with its original operation and frozen payload', () async {
    final fields = {'title':'Durable seminar document'};
    final requests = <Fields>[];
    var committed = false, online = true, submissions = 0;
    Future<dynamic> transport(String command, Fields envelope) async {
      requests.add(envelope);
      if (command == 'submitDraft') {
        submissions++;
        committed = true;
        online = false;
      }
      if (!online) throw const CampusException('unavailable', 'Local interruption');
      return {'confirmed':committed, if(committed) 'id':envelope['operation']};
    }
    var editor = await DraftEditor.restore(a, 'resource', 'guide', transport, () {});
    editor.change(fields);
    await expectLater(editor.submit((_) => fields), throwsA(isA<CampusException>()));
    expect(requests, hasLength(4));
    expect(editor.unconfirmed, isTrue);
    editor.dispose();
    await db.db.close();
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
    online = true;
    editor = await DraftEditor.restore(a, 'resource', 'guide', transport, () {});
    expect(editor.unconfirmed, isTrue);
    await editor.submit((_) => throw StateError('Frozen envelope expected'), lookupOnly:true);
    for(final request in requests) { expect(request,requests.first); }
    expect(submissions, 1);
    expect(await a.draft('guide'), isNull);
    editor.dispose();
  });
  test('resource draft bytes, verified local read and explicit copy removal stay account scoped',()async{
    final fields={'title':'Local notes','format':'pdf','size':photo.length,'digest':checksum(photo)};
    final saved=await a.save('notes','resource',0,fields,[photo]);
    expect((await a.photos('notes')).single,photo);
    await expectLater(a.save('notes','resource',saved.revision,fields,[photo,second]),throwsArgumentError);
    await a.download('guide','first','guide.pdf',photo.length,digest:checksum(photo));
    expect(await a.readVerifiedCopy('guide','first',checksum(photo),photo.length),isNull);
    expect(await a.inspectDownload('guide','first',completed:photo),'available');
    expect(await a.readVerifiedCopy('guide','first',checksum(photo),photo.length),photo);
    await a.removeCopy('guide','first');
    expect(await a.inventory(),isEmpty);
    expect((await a.photos('notes')).single,photo);
    final other=await db.activate('B',1,'different-session');
    expect(await other.draft('notes'),isNull);
    expect(await other.inventory(),isEmpty);
  });
  test('post edit restores its revision and category, including a saved clear', () async {
    const id = 'edit:software:original';
    final fields = <String, dynamic>{
      ...post, 'editPostId': 'original', 'expectedUpdate': 12345,
      'categoryId': 'catalog-entry', 'categoryName': 'Student life',
    };
    await a.save(id, 'post', 0, fields, null);
    await db.db.close();
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
    final recovered = (await a.draft(id))!;
    expect(recovered.fields, fields);
    final cleared = {...recovered.fields, 'categoryId': null}..remove('categoryName');
    await a.save(id, 'post', recovered.revision, cleared, null);
    await db.db.close();
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
    expect((await a.draft(id))!.fields, cleared);
  });
  test('compare-and-set rejects stale edit; quota rolls back both fields and media', () async {
    await a.save('draft', 'post', 0, post, [photo]);
    await expectLater(a.save('draft', 'post', 0, {}, []), throwsA(conflict));
    vault.full = true;
    await expectLater(
      a.save('draft', 'post', 1, {'content': 'changed'}, [second]),
      throwsA(
        isA<LocalFailure>().having(
          (e) => e.issue,
          'issue',
          LocalIssue.capacity,
        ),
      ),
    );
    expect((await a.draft('draft'))!.revision, 1);
    expect(await a.photos('draft'), [photo]);
  });
  test('shared media survives deletion; missing bytes and orphaned stages reconcile', () async {
    await a.save('one', 'post', 0, post, [photo]);
    await a.save('two', 'post', 0, post, [photo]);
    final orphan = File(
      '${vault.directory(a.generation).path}/interrupted.part',
    );
    await orphan.writeAsBytes([4]);
    await a.discard('one', 1);
    expect(await orphan.exists(), false);
    expect(await a.photos('two'), [photo]);
    await vault.file(a.generation, checksum(photo)).delete();
    expect(await a.photos('two'), [null]);
    expect((await a.draft('two'))!.fields, post);
  });
  test('download inventory distinguishes pending failed available missing and revoked bytes', () async {
    await a.download(
      'guide',
      'v1',
      'Study guide.pdf',
      photo.length,
      digest: checksum(photo),
    );
    expect(await a.inspectDownload('guide', 'v1'), 'pending');
    expect(await a.inspectDownload('guide', 'v1', completed: second), 'failed');
    expect(
      await a.inspectDownload('guide', 'v1', completed: photo),
      'available',
    );
    await vault.file(a.generation, checksum(photo)).delete();
    expect(await a.inspectDownload('guide', 'v1'), 'missing');
    expect(await a.inspectDownload('guide', 'v1', revoked: true), 'revoked');
    expect(await a.inspectDownload('guide', 'v1', completed: photo), 'revoked');
  });
  test('logout cleanup survives interruption; stale callbacks cannot cross accounts', () async {
    await a.save('post', 'post', 0, post, [photo]);
    await a.bookmark('r', true);
    await a.bookmark('r', true);
    expect(await a.bookmarks(), ['r']);
    vault.cleanupFails = true;
    await expectLater(
      db.logoutSession('sessionA'),
      throwsA(isA<FileSystemException>()),
    );
    expect(await db.db.query('cleanup'), hasLength(1));
    vault.cleanupFails = false;
    final b = await db.activate('B', 0, 'sessionB');
    expect(await b.drafts(), isEmpty);
    expect(await b.bookmarks(), isEmpty);
    expect(await vault.directory(a.generation).exists(), false);
    await expectLater(a.bookmark('old', true), throwsA(fenced));
    await expectLater(db.activate('A', 4, 'sessionA'), throwsA(fenced));
  });
  test(
    'account switch, unknown identity and epoch advance fence outstanding work',
    () async {
      final draft = await a.save('post', 'post', 0, post, [photo]);
      final op = await a.claim(draft, (_) => post);
      final fresh = await db.activate('A', 5, 'sessionA');
      expect(await fresh.drafts(), isEmpty);
      await expectLater(
        a.finish(op, 'confirmed', result: 'old'),
        throwsA(fenced),
      );
      await expectLater(db.activate('A', 4, 'sessionA'), throwsA(fenced));
      await expectLater(db.activate('', 0, ''), throwsA(fenced));
      await db.activate('B', 1, 'sessionB');
      await expectLater(fresh.verify(), throwsA(fenced));
    },
  );
  test('restart preserves immutable operation, lease and confirmed acknowledgement', () async {
    final draft = await a.save('post', 'post', 0, post, null);
    final op = await a.claim(draft, (_) => post);
    await expectLater(a.claim(draft, (_) => {}), throwsA(isA<LocalFailure>()));
    await expectLater(a.save('post', 'post', 1, {}, null), throwsA(pending));
    await db.db.close();
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
    await db.db.update(
      'operations',
      {'until_ms': 0},
      where: 'id=?',
      whereArgs: [op.id],
    );
    final replay = await a.claim(draft, (_) => {'changed': true});
    expect(replay.id, op.id);
    expect(replay.payload, post);
    await expectLater(a.finish(op, 'invalid'), throwsA(fenced));
    await a.finish(replay, 'confirmed', result: 'accepted');
    expect(await a.draft('post'), null);
    expect((await db.db.query('operations')).single['result'], 'accepted');
  });
  test('controlled unavailable, in-flight failure and lost acknowledgement reconcile once', () async {
    final receipts = <String, String>{};
    int sends = 0, phase = 0;
    Future<dynamic> transport(String command, Fields envelope) async {
      if (phase == 0) throw TimeoutException('unreachable');
      final id = envelope['operation'] as String;
      if (command == 'resolveDraft') {
        // FR-050/F04: both the acknowledgement and the immediate receipt
        // lookup are unavailable until the app restarts in phase three.
        if (phase == 2 && receipts.containsKey(id)) {
          throw TimeoutException('receipt delivery unavailable');
        }
        return {'confirmed': receipts.containsKey(id), 'id': receipts[id]};
      }
      sends++;
      if (phase == 1) throw TimeoutException('before server commit');
      receipts[id] = 'entity';
      if (phase == 2) throw TimeoutException('after server commit');
      return {'confirmed': true, 'id': 'entity'};
    }

    var editor = await DraftEditor.restore(
      a,
      'project',
      'project',
      transport,
      () {},
    );
    editor.change(project);
    await editor.flush();
    for (phase = 0; phase < 3; phase++) {
      await expectLater(
        editor.submit((_) => project),
        throwsA(isA<CampusException>()),
      );
      expect(await a.draft('project'), isNotNull);
    }
    editor.dispose();
    await db.db.close();
    db = await LocalDatabase.open(databaseFactoryFfi, path, vault);
    a = await db.activate('A', 4, 'sessionA');
    editor = await DraftEditor.restore(
      a,
      'project',
      'project',
      transport,
      () {},
    );
    await editor.submit((_) => project);
    expect(sends, 2);
    expect(receipts, hasLength(1));
    expect(await a.draft('project'), null);
    editor.dispose();
  });
  test('F04 recovers an immediately available receipt after acknowledgement loss', () async {
    String? committed;
    final envelopes = <Fields>[];
    var submits = 0;
    final editor = await DraftEditor.restore(a, 'project', 'project', (command, envelope) async {
      envelopes.add(Map.of(envelope));
      if (command == 'submitDraft') {
        submits++;
        committed = envelope['operation'] as String;
        throw TimeoutException('acknowledgement lost');
      }
      return {'confirmed': committed != null, 'id': committed};
    }, () {});
    addTearDown(editor.dispose);
    editor.change(project);
    await editor.submit((_) => project);
    expect(submits, 1);
    expect(envelopes, hasLength(3));
    expect(envelopes.every((item) => item['operation'] == committed), isTrue);
    expect(envelopes.last['payload'], envelopes.first['payload']);
    expect(editor.confirmedId, committed);
    expect(await a.draft('project'), isNull);
  });
  test('permanent rejection retains editable draft; next changed revision gets a fresh operation', () async {
    final ids = <String>[];
    final editor = await DraftEditor.restore(a, 'post', 'post', (
      name,
      env,
    ) async {
      if (name == 'resolveDraft') return {'confirmed': false};
      ids.add(env['operation']);
      throw const CampusException('invalid-argument', 'Invalid title');
    }, () {});
    editor.change(post);
    await expectLater(
      editor.submit((_) => post),
      throwsA(isA<CampusException>()),
    );
    await expectLater(editor.submit((_) => post), throwsA(isA<LocalFailure>()));
    editor.change({...post, 'title': 'Updated'});
    await expectLater(
      editor.submit((_) => editor.data!.fields),
      throwsA(isA<CampusException>()),
    );
    expect(ids.toSet(), hasLength(2));
    expect((await a.draft('post'))!.revision, 2);
    editor.dispose();
  });

  test('unexpected role change retires the outgoing generation and file tree',()async{
    await a.save('post','post',0,post,[photo]);
    await expectLater(db.activate('A',4,'sessionA',role:'Alumni'),throwsA(fenced));
    expect(await vault.directory(a.generation).exists(),false);
    await expectLater(a.drafts(),throwsA(fenced));
    final alumni=await db.activate('A',5,'freshSession',role:'Alumni');
    expect(await alumni.drafts(),isEmpty);
  });
  test('bounded sends and receipt-only recovery keep the saved revision',()async{
    final d=await a.save('post','post',0,post,null);
    for(var i=0;i<5;i++){
      final op=await a.claim(d,(_)=>post);expect(op.reconcileOnly,false);
      await a.finish(op,'retry');
    }
    final last=await a.claim(d,(_)=>post);expect(last.reconcileOnly,true);
    await a.finish(last,'retry');
    final editor=await DraftEditor.restore(a,'post','post',(command,env)async{
      expect(command,'resolveDraft');
      return {'confirmed':true,'id':'server-confirmed'};
    },(){});
    expect(editor.unconfirmed,true);
    await editor.submit((_)=>throw StateError('frozen operation required'),lookupOnly:true);
    expect(await a.draft('post'),null);
    editor.dispose();
  });
  test('failed upgrade rolls back earlier statements and retains original version',()async{
    final oldPath='${root.path}/migration.db';
    final old=await databaseFactoryFfi.openDatabase(oldPath,options:OpenDatabaseOptions(version:1,onCreate:(d,v)=>migrateLocal(d,0,v)));
    await old.insert('owners',{'slot':1,'uid':'A','epoch':4,'session':'sessionA','generation':a.generation});
    await old.insert('drafts',{'g':a.generation,'id':'one','kind':'post','payload':'{"content":"Keep me"}','revision':1,'updated':10});
    await old.execute('CREATE TABLE downloads(unexpected INTEGER)');
    await old.close();
    await expectLater(LocalDatabase.open(databaseFactoryFfi,oldPath,vault),throwsA(isA<LocalFailure>()));
    final intact=await databaseFactoryFfi.openDatabase(oldPath);
    expect(await intact.getVersion(),1);
    expect((await intact.query('drafts')).single['payload'],'{"content":"Keep me"}');
    expect((await intact.rawQuery('PRAGMA table_info(owners)')).any((r)=>r['name']=='role'),false);
    await intact.close();
  });
}
