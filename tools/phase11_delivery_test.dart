// Run explicitly with flutter test and CAMPUS_PHASE11_STACK naming a guarded local workspace.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:camp_connect_v2/features/academic_document.dart';
import 'package:camp_connect_v2/local/platform_native.dart';
import 'package:camp_connect_v2/local/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('live academic delivery finishing after identity changes cannot reach the next account', () async {
    final name = Platform.environment['CAMPUS_PHASE11_STACK'] ?? '';
    expect(name, matches(r'^campconnect-p03-[a-f0-9]{16}$'));
    final root = Directory('.phase03/$name');
    dynamic read(String file) =>
        jsonDecode(File('${root.path}/$file').readAsStringSync());
    expect(read('owner.json')['purpose'], 'disposable-synthetic');
    expect(read('owner.json')['name'], name);
    final config = read('test.json');
    final api = Uri.parse(config['SUPABASE_URL']);
    expect(api.scheme, 'http');
    expect(api.host, '127.0.0.1');
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    addTearDown(() => http.close(force: true));
    Future<HttpClientResponse> request(
      String path,
      String? token, [
      Fields? body,
    ]) async {
      final req = await http.openUrl(
        body == null ? 'GET' : 'POST',
        api.resolve(path),
      );
      req.followRedirects = false;
      req.headers.set('apikey', config['SUPABASE_PUBLISHABLE_KEY']);
      if (token != null) req.headers.set('authorization', 'Bearer $token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close();
      expect(
        res.statusCode,
        200,
        reason: 'Guarded loopback request must succeed',
      );
      return res;
    }

    Future<dynamic> jsonBody(HttpClientResponse res) async =>
        jsonDecode(await utf8.decoder.bind(res).join());
    final password = File('${root.path}/fixture-password').readAsStringSync();
    Future<dynamic> login(String address) async => jsonBody(
      await request('/auth/v1/token?grant_type=password', null, {
        'email': address,
        'password': password,
      }),
    );
    final first = await login('p03-student@student.riphahsahiwal.edu.pk');
    final next = await login('p03-alumni@campconnect.invalid');
    final fixture = read('phase11b-render.json');
    final String id = fixture['id'];
    final data = await jsonBody(
      await request(
        '/rest/v1/campus_records?collection=eq.resources&id=eq.$id',
        first['access_token'],
      ),
    );
    final Fields row = data.single['data'];
    final tmp = await Directory.systemTemp.createTemp('academic-switch-');
    final db = await LocalDatabase.open(
      databaseFactoryFfi,
      '${tmp.path}/device.db',
      FileVault('${tmp.path}/managed'),
    );
    addTearDown(() async {
      await db.db.close();
      await tmp.delete(recursive: true);
    });
    var current = await db.activate(first['user']['id'], 1, 'test-session-a');
    final started = Completer<void>(), release = Completer<void>();
    Future<dynamic> transport(String name, Fields fields) async {
      final res = await request('/functions/v1/campus', first['access_token'], {
        'action': name,
        'data': fields,
      });
      final bytes = await res.fold<BytesBuilder>(
        BytesBuilder(),
        (b, chunk) => b..add(chunk),
      );
      final value = bytes.takeBytes();
      expect(value.length, row['bytes']);
      expect(checksum(value), row['sha256']);
      started.complete();
      await release.future;
      return Uint8List.fromList(value);
    }

    final delivery = retrieveAcademicDocument(
      id,
      row,
      'download',
      true,
      () => current,
      transport,
    );
    final verification = expectLater(delivery, throwsA(fenced));
    await started.future.timeout(const Duration(seconds: 35));
    current = await db.activate(next['user']['id'], 1, 'test-session-b');
    release.complete();
    await verification;
    expect(await current.inventory(), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
