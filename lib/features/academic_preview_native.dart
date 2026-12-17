import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../backend/campus_backend.dart';
import '../local/session.dart';
import '../local/store.dart';

class AcademicPdfPreview extends StatefulWidget {
  const AcademicPdfPreview({
    super.key,
    this.directMessageId,
    required this.resource,
    required this.version,
    required this.size,
    required this.digest,
    required this.account,
  });
  final String? directMessageId;
  final String resource, version, digest;
  final int size;
  final LocalAccount account;
  @override
  State<AcademicPdfPreview> createState() => _AcademicPdfPreviewState();
}

class _AcademicPdfPreviewState extends State<AcademicPdfPreview> {
  int page = 1;
  late Future<({Uint8List image, int count})> rendered = render();
  Future<Uint8List> poppler(
    String exe,
    List<String> args,
    Uint8List pdf,
  ) async {
    final process = await Process.start(exe, args);
    final output = process.stdout.fold<BytesBuilder>(
      BytesBuilder(),
      (b, v) => b..add(v),
    );
    final errors = process.stderr.drain<void>();
    try {
      process.stdin.add(pdf);
      await process.stdin.close();
      final exit = await process.exitCode.timeout(const Duration(seconds: 12));
      final bytes = (await output).takeBytes();
      await errors;
      if (exit != 0) throw const FormatException('PDF preview unavailable.');
      return bytes;
    } finally {
      process.kill();
    }
  }

  Future<({Uint8List image, int count})> render() async {
    final number = page;
    final bytes = await campusAction('directFileDelivery', {
      'id': widget.resource,
      'messageId': widget.directMessageId,
      'fileId': widget.version,
    });
    if (!mounted ||
        !identical(DeviceSession.current, widget.account) ||
        bytes is! Uint8List ||
        bytes.length != widget.size ||
        checksum(bytes) != widget.digest) {
      throw fenced;
    }
    late Uint8List image;
    late int count;
    if (Platform.isAndroid) {
      final result = await const MethodChannel('campconnect/direct-pdf')
          .invokeMapMethod<String, dynamic>('render', {
            'bytes': bytes,
            'page': number,
          });
      image = result!['image'] as Uint8List;
      count = result['count'] as int;
    } else {
      final info = ascii.decode(
        await poppler('/usr/bin/pdfinfo', ['-'], bytes),
        allowInvalid: true,
      );
      count = int.parse(
        RegExp(r'^Pages:\s+(\d+)', multiLine: true).firstMatch(info)!.group(1)!,
      );
      image = await poppler('/usr/bin/pdftoppm', [
        '-f',
        '$number',
        '-l',
        '$number',
        '-scale-to',
        '1200',
        '-singlefile',
        '-png',
        '-',
      ], bytes);
    }
    if (!mounted || !identical(DeviceSession.current, widget.account)) {
      throw fenced;
    }
    return (image: image, count: count);
  }

  void go(int value) => setState(() {
    page = value;
    rendered = render();
  });
  @override
  Widget build(BuildContext context) {
    if (widget.directMessageId == null ||
        (!Platform.isAndroid && !Platform.isLinux)) {
      return const Center(
        child: Text(
          'Export the authorized PDF to open it in a document reader.',
        ),
      );
    }
    return FutureBuilder<({Uint8List image, int count})>(
      key: ValueKey(page),
      future: rendered,
      builder: (c, s) {
        if (s.hasError) {
          return const Center(
            child: Text(
              'Preview unavailable. Close the preview to download the file.',
            ),
          );
        }
        final result = s.data;
        if (result == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                child: Image.memory(
                  result.image,
                  semanticLabel: 'PDF page $page',
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: page > 1 ? () => go(page - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Page $page of ${result.count}'),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: page < result.count ? () => go(page + 1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
