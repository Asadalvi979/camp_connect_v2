import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'preview06a/home.dart';
import 'preview06a/review.dart';
import 'preview06a/system.dart';

void main() {
  if (kReleaseMode) {
    throw UnsupportedError(
      'Use a debug or profile build for the design preview.',
    );
  }
  final query = Uri.base.queryParameters;
  runApp(
    CampusDesignPreview(
      view: query['view'] ?? const String.fromEnvironment('PREVIEW_VIEW'),
      alumni:
          (query['role'] ?? const String.fromEnvironment('PREVIEW_ROLE')) ==
          'alumni',
    ),
  );
}

class CampusDesignPreview extends StatelessWidget {
  const CampusDesignPreview({super.key, this.view = '', this.alumni = false});
  final String view;
  final bool alumni;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'CampConnect · design preview',
    theme: Journal.theme(),
    routes: {
      '/': (_) => HomePreview(initialAlumni: alumni),
      '/states': (_) => const ReviewPage(boards: false, states: true),
      '/boards': (_) => const ReviewPage(boards: true),
      '/components': (_) => const ReviewPage(boards: false),
    },
    initialRoute: switch (view) {
      'states' => '/states',
      'boards' => '/boards',
      'components' => '/components',
      _ => '/',
    },
  );
}
