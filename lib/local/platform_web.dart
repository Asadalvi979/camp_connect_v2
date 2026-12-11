import 'package:sqflite_common/sqlite_api.dart';

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import 'media.dart';

Future<(DatabaseFactory, String, MediaVault)> localPlatform() async {
  if (!globalContext['SharedWorker'].isA<JSFunction>() ||
      !globalContext.has('indexedDB') ||
      !globalContext.has('caches') ||
      !web.window.isSecureContext) {
    throw UnsupportedError('Persistent browser storage is unavailable.');
  }
  // The adapter permits a dedicated-worker fallback. Test construction with the
  // identical script and worker name before allowing the shared database to open.
  if (globalContext['indexedDB'].isUndefinedOrNull ||
      globalContext['caches'].isUndefinedOrNull) {
    throw UnsupportedError('Browser storage is unavailable.');
  }
  final probe = web.SharedWorker(
    'sqflite_sw.js'.toJS,
    'sqflite_common_ffi_web'.toJS,
  );
  probe.port.close();
  return (databaseFactoryFfiWeb, 'campconnect-v1.db', BrowserVault());
}

class BrowserVault implements MediaVault {
  String name(String generation) {
    checkSegment(generation);
    return 'campconnect-media-$generation';
  }

  String key(String digest) {
    checkSegment(digest);
    return '${web.window.location.origin}/.campconnect-managed/$digest';
  }

  @override
  Future<void> put(String generation, String digest, Uint8List bytes) async {
    final cache = await web.window.caches.open(name(generation)).toDart;
    await cache.put(key(digest).toJS, web.Response(bytes.toJS)).toDart;
  }

  @override
  Future<Uint8List?> read(String generation, String digest) async {
    final cache = await web.window.caches.open(name(generation)).toDart;
    final result = await cache.match(key(digest).toJS).toDart;
    if (result == null) return null;
    return (await result.arrayBuffer().toDart).toDart.asUint8List();
  }

  @override
  Future<void> sweep(String generation, Set<String> keep) async {
    final storage = web.window.caches;
    if (keep.isEmpty) {
      await storage.delete(name(generation)).toDart;
      return;
    }
    final cache = await storage.open(name(generation)).toDart;
    for (final request in (await cache.keys().toDart).toDart) {
      if (!keep.contains(Uri.parse(request.url).pathSegments.last)) {
        await cache.delete(request).toDart;
      }
    }
  }
}
