import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class CampusEnvironment {
  const CampusEnvironment({
    required this.name,
    required this.url,
    required this.key,
    required this.binding,
  });

  const CampusEnvironment.fromBuild()
    : name = const String.fromEnvironment('CAMPUS_ENV'),
      url = const String.fromEnvironment('SUPABASE_URL'),
      key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
      binding = const String.fromEnvironment('CAMPUS_CONFIG_SHA256');

  final String name;
  final String url;
  final String key;
  final String binding;

  /// The manifest digest detects accidental mixing of independently issued
  /// build settings. It is public and does not authenticate the backend.
  String? problem({bool release = kReleaseMode}) {
    const localNames = {'development', 'test'};
    if (!{...localNames, 'staging', 'production'}.contains(name)) {
      return 'Choose a CAMPUS_ENV and its matching configuration file.';
    }
    final local = localNames.contains(name);
    if (release && local) {
      return 'Release builds require a staging or production configuration.';
    }
    if (local) {
      final match = RegExp(
        r'^http://(?:127\.0\.0\.1|10\.0\.2\.2):([1-9][0-9]{0,4})$',
      ).firstMatch(url);
      if (match == null || int.parse(match[1]!) > 65535) {
        return 'Development and test require the explicit loopback stack port.';
      }
    } else if (!RegExp(r'^https://[a-z0-9]{20}\.supabase\.co$').hasMatch(url)) {
      return 'Configure the approved HTTPS Supabase project origin.';
    }
    if (!RegExp(r'^sb_publishable_[A-Za-z0-9_-]{12,}$').hasMatch(key)) {
      return 'Use the public publishable key from the selected stack.';
    }
    final digest = sha256.convert(utf8.encode('$name\n$url\n$key')).toString();
    if (binding != digest) {
      return 'Configuration fields do not match the selected environment manifest.';
    }
    return null;
  }
}
