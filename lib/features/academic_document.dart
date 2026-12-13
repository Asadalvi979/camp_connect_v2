import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart' show MethodChannel;

import '../backend/campus_backend.dart';
import '../local/session.dart';
import '../local/store.dart';

const academicMaxBytes = 10000000;
const documentMime = {
  'pdf': 'application/pdf',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};
String? academicFormat(String name, int size) {
  if (name.contains('/') || name.contains('\\')) return null;
  final i = name.lastIndexOf('.');
  if (i <= 0 || size < 1 || size > academicMaxBytes) return null;
  final format = name.substring(i + 1).toLowerCase();
  return documentMime.containsKey(format) ? format : null;
}

String documentName(Map<String, dynamic> row) {
  final title = (row['title'] as String? ?? 'Resource')
      .replaceAll(RegExp(r'[^\w -]'), ' ')
      .trim();
  return '${title.isEmpty ? "Resource" : title}.${row['format']}';
}

Future<Uint8List> authorizedDocument(
  String id,
  Fields row,
  String purpose, {
  bool manage = false,
}) async {
  return retrieveAcademicDocument(
    id,
    row,
    purpose,
    manage,
    () => DeviceSession.current,
    campusAction,
  );
}

typedef AcademicTransport = Future<dynamic> Function(String, Fields);

Future<Uint8List> retrieveAcademicDocument(
  String id,
  Fields row,
  String purpose,
  bool manage,
  LocalAccount Function() currentAccount,
  AcademicTransport transport,
) async {
  final account = currentAccount();
  final version = row['version'] as String;
  void guard() {
    if (!identical(account, currentAccount())) throw fenced;
  }

  if (manage) {
    await account.download(
      id,
      version,
      documentName(row),
      row['bytes'],
      digest: row['sha256'],
    );
  }
  try {
    guard();
    if (!manage) {
      final entitlement = await transport('academicFileAccess', {
        'id': id,
        'version': version,
        'purpose': purpose,
      });
      guard();
      if (entitlement['size'] != row['bytes'] ||
          entitlement['digest'] != row['sha256']) {
        throw const CampusException(
          'integrity',
          'Refresh this resource before opening.',
        );
      }
      final copy = await account.readVerifiedCopy(
        id,
        version,
        row['sha256'],
        row['bytes'],
      );
      guard();
      if (copy != null) return copy;
    }
    final bytes = await transport('academicDelivery', {
      'id': id,
      'version': version,
      'purpose': purpose,
    });
    guard();
    await account.verify();
    if (bytes is! Uint8List ||
        bytes.length != row['bytes'] ||
        checksum(bytes) != row['sha256']) {
      throw const CampusException(
        'integrity',
        'The received file could not be verified.',
      );
    }
    if (manage &&
        await account.inspectDownload(id, version, completed: bytes) !=
            'available') {
      throw const CampusException(
        'integrity',
        'The device copy could not be verified.',
      );
    }
    guard();
    return bytes;
  } catch (e) {
    guard();
    if (manage) {
      await account.inspectDownload(
        id,
        version,
        failed: true,
        revoked:
            e is CampusException &&
            [
              'not-found',
              'permission-denied',
              'unauthenticated',
            ].contains(e.code),
      );
    }
    rethrow;
  }
}

Future<bool> exportDocument(String name, String mime, Uint8List bytes) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return await const MethodChannel('campconnect/academic-export')
            .invokeMethod<bool>('save', {
              'name': name,
              'mime': mime,
              'bytes': bytes,
            }) ??
        false;
  }
  final file = XFile.fromData(bytes, mimeType: mime, name: name);
  if (kIsWeb) {
    await file.saveTo(name);
    return true;
  }
  final location = await getSaveLocation(suggestedName: name);
  if (location == null) return false;
  await file.saveTo(location.path);
  return true;
}
