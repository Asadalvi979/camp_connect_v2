import 'dart:convert';

import 'package:camp_connect_v2/backend/campus_environment.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const local = 'http://127.0.0.1:54321';
  const key = 'sb_publishable_test_fixture_only';
  const hosted = 'https://abcdefghijklmnopqrst.supabase.co';
  CampusEnvironment config(
    String name,
    String url, {
    String client = key,
    String? pin,
  }) {
    return CampusEnvironment(
      name: name,
      url: url,
      key: client,
      binding:
          pin ?? sha256.convert(utf8.encode('$name\n$url\n$client')).toString(),
    );
  }

  test('missing, unknown and unpaired configuration fails closed', () {
    expect(config('', '').problem(), isNotNull);
    expect(config('preview', local).problem(), isNotNull);
    expect(config('test', local, client: '').problem(), isNotNull);
    final original = config('test', local);
    expect(
      config('development', local, pin: original.binding).problem(),
      isNotNull,
    );
    expect(
      config('test', local, client: '${key}2', pin: original.binding).problem(),
      isNotNull,
    );
    expect(
      config('test', 'http://127.0.0.1:54322', pin: original.binding).problem(),
      isNotNull,
    );
  });

  test(
    'development and test accept only explicit local origins and public keys',
    () {
      for (final name in ['development', 'test']) {
        expect(config(name, local).problem(), isNull);
        expect(config(name, 'http://10.0.2.2:54321').problem(), isNull);
        for (final url in [
          hosted,
          '$local/',
          '$local?q=x',
          '$local#fragment',
          'http://127.0.0.1:70000',
          'http://127.0.0.1.attacker.invalid:54321',
          'http://user@127.0.0.1:54321',
          'malformed',
        ]) {
          expect(config(name, url).problem(), isNotNull);
        }
        for (final value in [
          'sb_secret_test_fixture_only',
          'service_role',
          'jwt.placeholder.value',
        ]) {
          expect(config(name, local, client: value).problem(), isNotNull);
        }
        expect(config(name, local).problem(release: true), isNotNull);
      }
    },
  );

  test('hosted environments require a pinned HTTPS project origin', () {
    for (final name in ['staging', 'production']) {
      expect(config(name, hosted).problem(release: true), isNull);
      expect(config(name, local).problem(release: true), isNotNull);
      expect(
        config(name, hosted.replaceFirst('https', 'http')).problem(),
        isNotNull,
      );
      expect(config(name, '$hosted.invalid').problem(), isNotNull);
    }
  });
}
