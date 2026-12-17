// The parent message or session can change while a viewer is open. Authorize
// the preview independently and remove it on the next invalidation.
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
  });
  final String pair, message;
  final Fields file;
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
  late final Future<Uint8List> image = () async {
    final b = await campusAction('directFileDelivery', args);
    if (!identical(DeviceSession.current, account) ||
        b is! Uint8List ||
        b.length != widget.file['size'] ||
        checksum(b) != widget.file['digest']) {
      throw fenced;
    }
    return b;
  }();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.file['name'])),
    body: StreamBuilder<bool>(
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
        return FutureBuilder<Uint8List>(
          future: image,
          builder: (c, i) => Center(
            child: i.hasError
                ? const Text('Preview unavailable.')
                : i.hasData
                ? InteractiveViewer(
                    child: Image.memory(
                      i.data!,
                      semanticLabel: widget.file['name'],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    ),
  );
}
