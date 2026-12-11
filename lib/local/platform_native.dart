import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'media.dart';

Future<(DatabaseFactory, String, MediaVault)> localPlatform() async {
  final root = await getApplicationSupportDirectory();
  final path = '${root.path}/campconnect-local';
  await Directory(path).create(recursive: true);
  final factory = Platform.isLinux || Platform.isWindows
      ? databaseFactoryFfi
      : mobile.databaseFactory;
  return (factory, '$path/local.db', FileVault('$path/media'));
}

class FileVault implements MediaVault {
  FileVault(this.path);
  final String path;
  Directory directory(String generation) {
    checkSegment(generation);
    return Directory('$path/$generation');
  }

  File file(String generation, String digest) {
    checkSegment(digest);
    return File('${directory(generation).path}/$digest');
  }

  @override
  Future<void> put(String generation, String digest, Uint8List bytes) async {
    final target = file(generation, digest);
    await target.parent.create(recursive: true);
    final stage = File('${target.path}.part');
    await stage.writeAsBytes(bytes, flush: true);
    await stage.rename(target.path);
  }

  @override
  Future<Uint8List?> read(String generation, String digest) async {
    final target = file(generation, digest);
    return await target.exists() ? target.readAsBytes() : null;
  }

  @override
  Future<void> sweep(String generation, Set<String> keep) async {
    final dir = directory(generation);
    if (!await dir.exists()) return;
    if (keep.isEmpty) {
      await dir.delete(recursive: true);
      return;
    }
    await for (final item in dir.list(followLinks: false)) {
      if (!keep.contains(item.uri.pathSegments.last)) await item.delete();
    }
  }
}
