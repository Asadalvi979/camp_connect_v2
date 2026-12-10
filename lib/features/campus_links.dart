import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Uri? campusHttpsLink(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.contains(RegExp(r'[\s\\\x00-\x1f\x7f]'))) return null;
  final uri = Uri.tryParse(text);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

Future<void> openCampusLink(
  BuildContext context,
  Uri uri, {
  required String failureMessage,
}) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } on Exception {
    // A device may have no application available to open the link.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(failureMessage)));
  }
}
