import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget academicPdfPreview(Uint8List bytes) => HtmlElementView.fromTagName(
  tagName: 'iframe',
  onElementCreated: (element) {
    final frame = element as web.HTMLIFrameElement;
    frame.title = 'Academic PDF preview';
    frame.style.border = '0';
    frame.onLoad.first.then(
      (_) => frame.contentWindow?.postMessage(
        bytes.toJS,
        web.window.location.origin.toJS,
      ),
    );
    frame.src = Uri.base.resolve('academic-preview/index.html').toString();
  },
);
