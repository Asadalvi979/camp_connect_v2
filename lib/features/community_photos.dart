import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart'
    if (dart.library.js_interop) 'community_photo_picker_web.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show FileOptions, StorageException;

import '../backend/campus_backend.dart';
import '../backend/authorized_refresh.dart';
import '../design/post_photo_carousel.dart';
export '../design/post_photo_carousel.dart';

const maxPostPhotos = 5;
const _maxPhotoBytes = 5 * 1024 * 1024;
const _bucket = 'community-post-photos';

List<String> postPhotoPaths(dynamic value) =>
    value is List ? value.whereType<String>().take(maxPostPhotos).toList() : [];

class PostPhoto {
  PostPhoto._(
    this.bytes,
    this.extension,
    this.mimeType,
    this.hash,
    this.aspectRatio,
  );
  final Uint8List bytes;
  final String extension, mimeType, hash;
  final double aspectRatio;

  static Future<PostPhoto> read(XFile file) async {
    if (await file.length() > _maxPhotoBytes) {
      throw const CampusException(
        'size',
        'Each photo must be 5 MB or smaller.',
      );
    }
    var bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > _maxPhotoBytes) {
      throw const CampusException(
        'size',
        'Choose a nonempty photo up to 5 MB.',
      );
    }
    bool matches(List<int> prefix, [int offset = 0]) =>
        bytes.length >= offset + prefix.length &&
        prefix.asMap().entries.every(
          (entry) => bytes[offset + entry.key] == entry.value,
        );
    final (String extension, _) = switch (bytes) {
      _ when matches([0xff, 0xd8, 0xff]) => ('jpg', 'image/jpeg'),
      _ when matches([137, 80, 78, 71, 13, 10, 26, 10]) => ('png', 'image/png'),
      _
          when matches(ascii.encode('RIFF')) &&
              matches(ascii.encode('WEBP'), 8) =>
        ('webp', 'image/webp'),
      _ => throw const CampusException(
        'format',
        'Choose a JPG, PNG or WebP photo.',
      ),
    };
    late double ratio;
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      ratio = frame.image.width / frame.image.height;
      try {
        if (frame.image.width * frame.image.height > 8000000) {
          throw const FormatException();
        }
        // Preserve plain PNG bytes for durable operations and photo ordering.
        // Normalize images with metadata, indexed palettes or another encoding.
        bool plainPng =
            extension == 'png' &&
            bytes.length > 32 &&
            bytes[24] == 8 &&
            [0, 2, 4, 6].contains(bytes[25]) &&
            bytes[28] == 0;
        for (int offset = 8; plainPng && offset + 12 <= bytes.length;) {
          final type = String.fromCharCodes(
            bytes.sublist(offset + 4, offset + 8),
          );
          plainPng = ['IHDR', 'IDAT', 'IEND'].contains(type);
          offset += 12 + ByteData.sublistView(bytes).getUint32(offset);
        }
        if (!plainPng) {
          final pixels = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          if (pixels == null) throw const FormatException();
          bytes = pixels.buffer.asUint8List(
            pixels.offsetInBytes,
            pixels.lengthInBytes,
          );
        }
      } finally {
        frame.image.dispose();
      }
    } catch (_) {
      throw const CampusException(
        'format',
        'This photo could not be opened. Choose another.',
      );
    } finally {
      codec?.dispose();
    }
    if (bytes.length > _maxPhotoBytes) {
      throw const CampusException(
        'size',
        'Decoded photo exceeds the upload limit.',
      );
    }
    return PostPhoto._(
      bytes,
      'png',
      'image/png',
      sha256.convert(bytes).toString(),
      ratio,
    );
  }
}

Future<List<XFile>> choosePostPhotos() => openFiles(
  acceptedTypeGroups: [
    const XTypeGroup(
      label: 'Photos',
      extensions: ['jpg', 'jpeg', 'png', 'webp'],
      mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
      uniformTypeIdentifiers: [
        'public.jpeg',
        'public.png',
        'org.webmproject.webp',
      ],
    ),
  ],
);

const _artworkBucket = 'community-artwork';

String communityCreationId(String actor, String operation) =>
    sha256.convert(utf8.encode('$actor:$operation')).toString();

Future<String> stageCommunityArtwork(
  String communityId,
  PostPhoto photo,
) async {
  final actor = campusAuth.currentUser?.id;
  if (actor == null) throw const CampusException('session', 'Sign in again.');
  final path = '$communityId/$actor/${photo.hash}.png';
  try {
    await campusClient.storage
        .from(_artworkBucket)
        .uploadBinary(
          path,
          photo.bytes,
          fileOptions: const FileOptions(
            contentType: 'image/png',
            cacheControl: '0',
          ),
        );
  } on StorageException catch (error) {
    if (error.statusCode != '409' &&
        error.error != 'Duplicate' &&
        error.error != 'ResourceAlreadyExists') {
      rethrow;
    }
  }
  return path;
}

Future<Uint8List> loadCommunityArtwork(String path) =>
    campusClient.storage.from(_artworkBucket).download(path);

/// One instance per open composer. Retries reuse uploaded files and the post ID.
class CommunityPostDraft {
  CommunityPostDraft(
    this.communityId,
    this.uid,
    this.operationId, {
    this.editId,
    this.published = const {},
  });
  final String communityId, uid, operationId;
  final String? editId;
  final Set<String> published;
  final _uploaded = <String>{};
  late final _postId =
      editId ?? sha256.convert(utf8.encode('$uid:$operationId')).toString();
  String path(PostPhoto photo) =>
      '$communityId/$_postId/$uid/${photo.hash}.${photo.extension}';

  Future<void> upload(
    List<PostPhoto> photos,
    ValueChanged<String> onProgress,
    Future<void> Function() verify,
  ) async {
    final paths = <String>[];
    for (final photo in photos) {
      final name = path(photo);
      paths.add(name);
      if (_uploaded.contains(name) || published.contains(name)) continue;
      onProgress('Uploading photo ${paths.length} of ${photos.length}…');
      await verify();
      try {
        await campusClient.storage
            .from(_bucket)
            .uploadBinary(
              name,
              photo.bytes,
              fileOptions: FileOptions(
                contentType: photo.mimeType,
                cacheControl: '0',
              ),
            );
      } on StorageException catch (e) {
        if (e.statusCode != '409' &&
            e.error != 'Duplicate' &&
            e.error != 'ResourceAlreadyExists') {
          throw const CampusException(
            'upload',
            'Photo upload failed. Your draft is here. Try again.',
          );
        }
      }
      _uploaded.add(name);
    }
    onProgress('Publishing…');
  }
}

Future<Uint8List> loadPostPhoto(String path) =>
    campusClient.storage.from(_bucket).download(path);

class StoredPostPhoto extends StatefulWidget {
  const StoredPostPhoto({
    super.key,
    required this.path,
    this.load = loadPostPhoto,
  });
  final Future<Uint8List> Function(String) load;
  final String path;
  @override
  State<StoredPostPhoto> createState() => _StoredPostPhotoState();
}

class _StoredPostPhotoState extends State<StoredPostPhoto> {
  Stream<Uint8List?> watch() {
    if (widget.load != loadPostPhoto && widget.load != loadCommunityArtwork) {
      return Stream.fromFuture(widget.load(widget.path));
    }
    return authorizedSnapshots<Uint8List?>(
      read: () => widget.load(widget.path),
      changes: communityAccessChanges(),
      session: () => campusReadSession,
      pendingValue: () => null,
    );
  }

  late var download = watch();
  @override
  void didUpdateWidget(StoredPostPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.load != widget.load) {
      download = watch();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Uint8List?>(
    key: ValueKey(download),
    stream: download,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        final failure = snapshot.error;
        if (failure is StorageException &&
            ['401', '403', '404'].contains(failure.statusCode)) {
          return const Center(
            child: Text('Photo unavailable or access has changed.'),
          );
        }
        return Center(
          child: TextButton.icon(
            onPressed: () {
              setState(() => download = watch());
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry photo'),
          ),
        );
      }
      final bytes = snapshot.data;
      if (bytes == null) {
        return const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading photo'),
        );
      }
      return PostPhotoImage(bytes: bytes);
    },
  );
}

class StoredPostGallery extends StatelessWidget {
  const StoredPostGallery({
    super.key,
    required this.paths,
    this.allowViewer = false,
  });
  final List<String> paths;
  final bool allowViewer;
  @override
  Widget build(BuildContext context) => PostPhotoCarousel(
    key: ValueKey(paths.join('|')),
    count: paths.length,
    // The discussion supplies current membership. Every viewer page requests
    // the authenticated object again and listens for access changes.
    allowViewer: allowViewer,
    itemBuilder: (_, i) =>
        StoredPostPhoto(key: ValueKey(paths[i]), path: paths[i]),
  );
}

class PostPhotoImage extends StatelessWidget {
  const PostPhotoImage({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => Image.memory(
    bytes,
    fit: BoxFit.contain,
    cacheWidth: 1080,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const Center(child: Text('Photo unavailable')),
  );
}
