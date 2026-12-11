import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'preview06a/system.dart';
import 'preview06a1/forms.dart';
import 'preview06a1/home.dart';
import 'preview06a1/media.dart';
import 'preview06a1/posts.dart';
import 'preview06a1/showcase.dart';

void main() {
  if (kReleaseMode) {
    throw UnsupportedError('Use a development build for design review.');
  }
  final query = Uri.base.queryParameters;
  runApp(
    RefinementPreview(
      view: query['view'] ?? const String.fromEnvironment('PREVIEW_VIEW'),
      alumni:
          (query['role'] ?? const String.fromEnvironment('PREVIEW_ROLE')) ==
          'alumni',
      sample: query['sample'] == '1',
      largeText: query['text'] == '200',
    ),
  );
}

class RefinementPreview extends StatefulWidget {
  const RefinementPreview({
    super.key,
    this.view = '',
    this.alumni = false,
    this.sample = false,
    this.largeText = false,
  });
  final String view;
  final bool alumni, sample, largeText;
  @override
  State<RefinementPreview> createState() => _RefinementPreviewState();
}

class _RefinementPreviewState extends State<RefinementPreview> {
  late bool alumni = widget.alumni;
  final studentDrafts = ReviewDrafts(), alumniDrafts = ReviewDrafts();
  ReviewDrafts get drafts => alumni ? alumniDrafts : studentDrafts;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CampConnect · isolated design review',
    debugShowCheckedModeBanner: false,
    theme: Journal.theme(),
    builder: (c, child) => widget.largeText
        ? MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          )
        : child!,
    routes: {
      '/': (_) => RefinedHome(
        key: ValueKey(alumni),
        alumni: alumni,
        drafts: drafts,
        onRole: (v) => setState(() => alumni = v),
      ),
      '/project': (_) =>
          DraftEditor(drafts: drafts, project: true, example: widget.sample),
      '/project-preview': (_) => DraftEditor(
        drafts: drafts,
        project: true,
        example: true,
        review: true,
      ),
      '/post': (_) => LayoutBuilder(
        builder: (c, box) {
          final page = DraftEditor(
            drafts: drafts,
            project: false,
            example: widget.sample,
          );
          if (box.maxWidth < 680) return page;
          return Scaffold(
            backgroundColor: Journal.paper,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 610,
                  maxHeight: 740,
                ),
                child: page,
              ),
            ),
          );
        },
      ),
      '/gallery': (_) => Gallery(feedItems.first.media),
      '/components': (_) => RefinementShowcase(states: false, drafts: drafts),
      '/states': (_) => RefinementShowcase(states: true, drafts: drafts),
    },
    initialRoute:
        [
          'project',
          'project-preview',
          'post',
          'gallery',
          'components',
          'states',
        ].contains(widget.view)
        ? '/${widget.view}'
        : '/',
  );
}
