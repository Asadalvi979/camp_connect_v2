import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../backend/campus_backend.dart';
import '../backend/campus_environment.dart';
import '../local/session.dart';
import '../local/store.dart';

@JS('attachAcademicPreview')
external JSFunction _attach(
  web.HTMLIFrameElement frame,
  JSString endpoint,
  JSString key,
  JSNumber size,
  JSString digest,
  JSFunction token,
);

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
  JSFunction? _close;
  StreamSubscription<dynamic>? _auth;

  JSString? _token() {
    try {
      if (mounted && identical(widget.account, DeviceSession.current)) {
        return campusAuth.currentSession?.accessToken.toJS;
      }
    } on LocalFailure {
      return null;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _auth = campusAuth.onAuthStateChange.listen((_) {
      if (_token() == null) _close?.callAsFunction();
    });
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (element) {
      if (!mounted) return;
      final frame = element as web.HTMLIFrameElement;
      frame.title = 'Protected PDF preview';
      frame.style.border = '0';
      const env = CampusEnvironment.fromBuild();
      final endpoint = Uri.parse(env.url).replace(
        path: widget.directMessageId == null ? '/functions/v1/campus/academic-preview' : '/functions/v1/campus/direct-preview',
        queryParameters: {'id': widget.resource, 'version': widget.version, if(widget.directMessageId != null) 'messageId':widget.directMessageId!},
      );
      _close = _attach(
        frame,
        endpoint.toString().toJS,
        env.key.toJS,
        widget.size.toJS,
        widget.digest.toJS,
        _token.toJS,
      );
    },
  );

  @override
  void dispose() {
    _close?.callAsFunction();
    _auth?.cancel();
    super.dispose();
  }
}
