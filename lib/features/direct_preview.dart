// The parent message or session can change while a viewer is open. Authorize
// the preview independently and remove it on the next invalidation.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../backend/authorized_refresh.dart';
import '../backend/campus_backend.dart';
import '../local/session.dart';
import '../local/store.dart';
import 'academic_preview_native.dart'
    if (dart.library.js_interop) 'academic_preview_web.dart';

class DirectPreview extends StatefulWidget {
  const DirectPreview({
    super.key,
    required this.pair,
    required this.message,
    required this.file,
    this.inline = false,
  });
  final String pair, message;
  final Fields file;
  final bool inline;
  @override
  State<DirectPreview> createState() => _DirectPreviewState();
}

class _DirectPreviewState extends State<DirectPreview> {
  late final owner = campusReadSession;
  late final account = DeviceSession.current;
  late final args = <String, dynamic>{
    'id': widget.pair,
    'messageId': widget.message,
    'fileId': widget.file['id'],
  };
  late final access = authorizedSnapshots<bool>(
    read: () async {
      final f = await campusAction('directFileAccess', args);
      return identical(DeviceSession.current, account) &&
          f['digest'] == widget.file['digest'];
    },
    changes: communityAccessChanges('conversations'),
    session: () => campusReadSession,
    pendingValue: () => false,
  );
  Future<Uint8List> loadImage() async {
    final b = await campusAction('directFileDelivery', args);
    if (!identical(DeviceSession.current, account) ||
        b is! Uint8List ||
        b.length != widget.file['size'] ||
        checksum(b) != widget.file['digest']) {
      throw fenced;
    }
    return b;
  }

  @override
  Widget build(BuildContext context) {
    final content = StreamBuilder<bool>(
      stream: access,
      builder: (c, s) {
        if (owner != campusReadSession || s.hasError) {
          return const Center(child: Text('Attachment unavailable.'));
        }
        if (s.data != true) {
          return const Center(child: CircularProgressIndicator());
        }
        if (widget.file['format'] == 'pdf') {
          return AcademicPdfPreview(
            resource: widget.pair,
            directMessageId: widget.message,
            version: widget.file['id'],
            size: widget.file['size'],
            digest: widget.file['digest'],
            account: account,
          );
        }
        return _ProtectedImage(
          load: loadImage,
          label: widget.file['name'],
          inline: widget.inline,
        );
      },
    );
    return widget.inline
        ? content
        : Scaffold(
            appBar: AppBar(title: Text(widget.file['name'])),
            body: content,
          );
  }
}

class _ProtectedImage extends StatefulWidget {
  const _ProtectedImage({
    required this.load,
    required this.label,
    required this.inline,
  });
  final Future<Uint8List> Function() load;
  final String label;
  final bool inline;
  @override
  State<_ProtectedImage> createState() => _ProtectedImageState();
}

class _ProtectedImageState extends State<_ProtectedImage> {
  late final bytes = widget.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: bytes,
    builder: (context, s) {
      if (s.hasError) return const Center(child: Text('Preview unavailable.'));
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final img = EphemeralImage(bytes: s.requireData, label: widget.label);
      return widget.inline ? img : Center(child: InteractiveViewer(child: img));
    },
  );
}

/// Private pixels belong to this mounted view and never enter Flutter's shared image cache.
class EphemeralImage extends StatefulWidget {
  const EphemeralImage({super.key, required this.bytes, required this.label});
  final Uint8List bytes;
  final String label;
  @override
  State<EphemeralImage> createState() => _EphemeralImageState();
}

class _EphemeralImageState extends State<EphemeralImage> {
  ui.Image? frame;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    decode();
  }

  @override
  void didUpdateWidget(EphemeralImage old) {
    super.didUpdateWidget(old);
    if (!identical(old.bytes, widget.bytes)) {
      frame?.dispose();
      frame = null;
      failed = false;
      decode();
    }
  }

  Future<void> decode() async {
    final source = widget.bytes;
    try {
      final codec = await ui.instantiateImageCodec(source);
      try {
        final pixels = (await codec.getNextFrame()).image;
        if (!mounted || !identical(source, widget.bytes)) {
          pixels.dispose();
          return;
        }
        setState(() => frame = pixels);
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted && identical(source, widget.bytes)) {
        setState(() => failed = true);
      }
    }
  }

  @override
  void dispose() {
    frame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: widget.label,
    child: failed
        ? const Icon(Icons.broken_image_outlined)
        : frame == null
        ? const Center(child: CircularProgressIndicator())
        : RawImage(image: frame, fit: BoxFit.contain),
  );
}

class DirectAttachmentCard extends StatefulWidget {
  const DirectAttachmentCard({
    super.key,
    required this.pair,
    required this.message,
    required this.file,
    required this.onPreview,
    required this.onDownload,
  });
  final String pair, message;
  final Fields file;
  final VoidCallback onPreview, onDownload;
  @override
  State<DirectAttachmentCard> createState() => _DirectAttachmentCardState();
}

class _DirectAttachmentCardState extends State<DirectAttachmentCard> {
  bool thumbnail = false;
  @override
  Widget build(BuildContext context) {
    final file = widget.file, format = file['format'];
    final image = ['jpg', 'png', 'jpeg'].contains(format);
    final icon = switch (format) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'xlsx' => Icons.table_chart_outlined,
      'pptx' => Icons.slideshow_outlined,
      'docx' => Icons.description_outlined,
      _ => Icons.image_outlined,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    file['name'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              '${format.toString().toUpperCase()} · ${(file['size'] / 1000).toStringAsFixed(1)} kB',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (image && thumbnail)
              SizedBox(
                height: 128,
                width: 180,
                child: DirectPreview(
                  pair: widget.pair,
                  message: widget.message,
                  file: file,
                  inline: true,
                ),
              ),
            Wrap(
              children: [
                if (image)
                  TextButton(
                    onPressed: () => setState(() => thumbnail = !thumbnail),
                    child: Text(
                      thumbnail ? 'Hide thumbnail' : 'Show thumbnail',
                    ),
                  ),
                if (image || format == 'pdf')
                  TextButton(
                    onPressed: widget.onPreview,
                    child: const Text('Preview'),
                  ),
                TextButton(
                  onPressed: widget.onDownload,
                  child: const Text('Download'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
