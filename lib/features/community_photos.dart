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

const maxPostPhotos = 5;
const _maxPhotoBytes = 5 * 1024 * 1024;
const _bucket = 'community-post-photos';

List<String> postPhotoPaths(dynamic value) =>
    value is List ? value.whereType<String>().take(maxPostPhotos).toList() : [];

class PostPhoto {
  PostPhoto._(this.bytes, this.extension, this.mimeType, this.hash);
  final Uint8List bytes;
  final String extension, mimeType, hash;

  static Future<PostPhoto> read(XFile file) async {
    if (await file.length() > _maxPhotoBytes) {
      throw const CampusException(
        'size',
        'Each photo must be 5 MB or smaller.',
      );
    }
    final bytes = await file.readAsBytes();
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
    final (String extension, String mime) = switch (bytes) {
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
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      descriptor.dispose();
    } catch (_) {
      throw const CampusException(
        'format',
        'This photo could not be opened. Choose another.',
      );
    } finally {
      buffer.dispose();
    }
    return PostPhoto._(
      bytes,
      extension,
      mime,
      sha256.convert(bytes).toString(),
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

/// One instance per open composer. Retries reuse uploaded files and the post ID.
class CommunityPostDraft {
  CommunityPostDraft(this.communityId, this.uid, this.operationId);
  final String communityId, uid, operationId;
  final _uploaded = <String>{};
  final _attempted = <String>{};
  final _committed = <String>{};
  late final _postId = sha256
      .convert(utf8.encode('$uid:$operationId'))
      .toString();
  String path(PostPhoto photo) =>
      '$communityId/$_postId/$uid/${photo.hash}.${photo.extension}';

  Future<void> publish(
    String title,
    String body,
    List<PostPhoto> photos,
    ValueChanged<String> onProgress,
  ) async {
    final paths = <String>[];
    for (final photo in photos) {
      final name = path(photo);
      paths.add(name);
      if (_uploaded.contains(name)) continue;
      onProgress('Uploading photo ${paths.length} of ${photos.length}…');
      _attempted.add(name);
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
    try {
      await campusAction(photos.isEmpty ? 'publishPost' : 'publishPhotoPost', {
        'operationId': operationId,
        'communityId': communityId,
        'title': title,
        'content': body,
        if (paths.isNotEmpty) 'photoPaths': paths,
      });
    } on CampusException catch (error) {
      if (error.code == 'failed-precondition') {
        _uploaded.clear();
        await _discard(paths);
      }
      rethrow;
    }
    _committed.addAll(paths);
  }

  Future<void> discardUnused() => _discard(_attempted.difference(_committed));

  Future<void> _discard(Iterable<String> unused) async {
    if (unused.isEmpty) return;
    try {
      // Storage policies also protect a post committed just before a lost response.
      await campusClient.storage.from(_bucket).remove(unused.toList());
    } catch (_) {
      // The network may still be offline when a draft is closed.
    }
  }
}

Future<Uint8List> loadPostPhoto(String path) =>
    campusClient.storage.from(_bucket).download(path);

class StoredPostPhoto extends StatefulWidget {
  const StoredPostPhoto({super.key, required this.path});
  final String path;
  @override
  State<StoredPostPhoto> createState() => _StoredPostPhotoState();
}

class _StoredPostPhotoState extends State<StoredPostPhoto> {
  late var download = loadPostPhoto(widget.path);
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: download,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton.icon(
            onPressed: () =>
                setState(() => download = loadPostPhoto(widget.path)),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry photo'),
          ),
        );
      }
      final bytes = snapshot.data;
      if (bytes == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return PostPhotoImage(bytes: bytes);
    },
  );
}

class StoredPostGallery extends StatelessWidget {
  const StoredPostGallery({super.key, required this.paths});
  final List<String> paths;
  @override
  Widget build(BuildContext context) => PostPhotoCarousel(
    count: paths.length,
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

/// The preview and the published post share the same order and navigation.
class PostPhotoCarousel extends StatefulWidget {
  const PostPhotoCarousel({
    super.key,
    required this.count,
    required this.itemBuilder,
    this.onRemove,
    this.onMoveEarlier,
  });
  final int count;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<int>? onRemove, onMoveEarlier;
  @override
  State<PostPhotoCarousel> createState() => _PostPhotoCarouselState();
}

class _PostPhotoCarouselState extends State<PostPhotoCarousel> {
  final pages = PageController(keepPage: false);
  int index = 0;
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void go(int target) => pages.animateToPage(
    target,
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOut,
  );
  @override
  Widget build(BuildContext context) {
    if (widget.count == 0) return const SizedBox.shrink();
    final current = index.clamp(0, widget.count - 1);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ColoredBox(
            color: colors.surfaceContainerLow,
            child: SizedBox(
              height: (MediaQuery.sizeOf(context).width * 0.65).clamp(
                150.0,
                340.0,
              ),
              child: PageView.builder(
                controller: pages,
                itemCount: widget.count,
                onPageChanged: (n) => setState(() => index = n),
                itemBuilder: (context, n) => Semantics(
                  image: true,
                  label: 'Photo ${n + 1} of ${widget.count}',
                  child: widget.itemBuilder(context, n),
                ),
              ),
            ),
          ),
        ),
        if (widget.count > 1 || widget.onRemove != null)
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.count > 1) ...[
                IconButton(
                  tooltip: 'Previous photo',
                  onPressed: current == 0 ? null : () => go(current - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${current + 1} / ${widget.count}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                IconButton(
                  tooltip: 'Next photo',
                  onPressed: current + 1 == widget.count
                      ? null
                      : () => go(current + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
              if (widget.onMoveEarlier != null && widget.count > 1)
                IconButton(
                  tooltip: 'Move photo earlier',
                  icon: const Icon(Icons.arrow_back_outlined),
                  onPressed: current == 0
                      ? null
                      : () {
                          widget.onMoveEarlier!(current);
                          pages.jumpToPage(current - 1);
                        },
                ),
              if (widget.onRemove != null)
                IconButton(
                  tooltip: 'Remove photo',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => widget.onRemove!(current),
                ),
            ],
          ),
      ],
    );
  }
}
