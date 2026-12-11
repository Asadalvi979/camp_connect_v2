import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../preview06a/poster.dart';
import '../preview06a/system.dart';

enum SampleImage {
  sketch('Library route sketch', 1.60),
  workshop('Workshop discussion', 568 / 870),
  walk('Photo walk invitation', 2.60);

  const SampleImage(this.label, this.ratio);
  final String label;
  final double ratio;
}

Widget mediaArt(SampleImage item) => switch (item) {
  SampleImage.workshop => Image.asset(
    'assets/images/home-study.webp',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  ),
  SampleImage.walk => const WalkPrint(),
  SampleImage.sketch => const CustomPaint(painter: _RouteSketch()),
};

/// An illustrative attachment from the synthetic project team, not a campus map.
class _RouteSketch extends CustomPainter {
  const _RouteSketch();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400, size.height / 250);
    final p = Paint();
    void fill(Color color, Rect box) => canvas.drawRect(
      box,
      p
        ..style = PaintingStyle.fill
        ..color = color,
    );
    void line(Color color, double w, Offset a, Offset b) => canvas.drawLine(
      a,
      b,
      p
        ..color = color
        ..strokeWidth = w,
    );
    void label(
      String s,
      double x,
      double y,
      double font, {
      bool serif = false,
      Color color = Journal.ink,
    }) {
      final t = TextPainter(
        text: TextSpan(
          text: s,
          style: serif
              ? Journal.serif(font, color: color)
              : Journal.type(font, color: color, weight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, Offset(x, y));
    }

    fill(const Color(0xffe7eddf), const Rect.fromLTWH(0, 0, 400, 250));
    for (var x = 0; x < 400; x += 18) {
      line(
        const Color(0xffd7e0d1),
        .6,
        Offset(x.toDouble(), 0),
        Offset(x.toDouble(), 250),
      );
    }
    for (var y = 0; y < 250; y += 18) {
      line(
        const Color(0xffd7e0d1),
        .6,
        Offset(0, y.toDouble()),
        Offset(400, y.toDouble()),
      );
    }
    const cream = Color(0xfffaf7e9), building = Color(0xffbdcabc);
    for (final box in [
      const Rect.fromLTWH(46, 103, 70, 31),
      const Rect.fromLTWH(182, 87, 49, 28),
      const Rect.fromLTWH(267, 55, 83, 29),
      const Rect.fromLTWH(227, 161, 56, 34),
      const Rect.fromLTWH(310, 151, 54, 42),
    ]) {
      fill(building, box);
      canvas.drawRect(
        box,
        p
          ..style = PaintingStyle.stroke
          ..color = const Color(0xff8fa397)
          ..strokeWidth = 1,
      );
      p.style = PaintingStyle.fill;
    }
    for (final (a, b) in [
      (const Offset(0, 200), const Offset(400, 87)),
      (const Offset(148, 250), const Offset(105, 73)),
      (const Offset(250, 48), const Offset(317, 250)),
    ]) {
      line(cream, 14, a, b);
    }
    final route = Path()
      ..moveTo(57, 183)
      ..lineTo(138, 161)
      ..lineTo(151, 178)
      ..lineTo(275, 141)
      ..lineTo(268, 119)
      ..lineTo(306, 108);
    canvas.drawPath(
      route,
      p
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 4
        ..color = Journal.navy,
    );
    p.style = PaintingStyle.fill;
    for (final c in [const Offset(57, 183), const Offset(306, 108)]) {
      canvas.drawCircle(c, 6, p..color = Journal.navy);
      canvas.drawCircle(c, 2.7, p..color = Journal.goldLight);
    }
    label('CAMPUS ACCESS STUDY', 16, 11, 9);
    label('Library approach', 15, 26, 27, serif: true);
    label('Courtyard', 20, 194, 11);
    label('Library', 313, 94, 11);
    fill(Journal.navy, const Rect.fromLTWH(0, 221, 400, 29));
    label('FIELD SKETCH  /  PROPOSED ROUTE', 14, 229, 9, color: Colors.white);
    label('01', 365, 226, 13, color: Journal.goldLight);
  }

  @override
  bool shouldRepaint(_RouteSketch oldDelegate) => false;
}

class ImageTile extends StatelessWidget {
  const ImageTile(this.item, {super.key, this.background = Journal.paper});
  final Color background;
  final SampleImage item;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: item.label,
    child: ColoredBox(
      color: background,
      child: Center(
        child: AspectRatio(
          aspectRatio: item.ratio,
          child: ExcludeSemantics(child: mediaArt(item)),
        ),
      ),
    ),
  );
}

/// Displays attachments in the order supplied by the editor or feed.
class PostMedia extends StatefulWidget {
  const PostMedia(this.images, {super.key})
    : start = 0,
      fullScreen = false,
      onPageChanged = null;
  const PostMedia._viewer(
    this.images, {
    required this.start,
    this.onPageChanged,
  }) : fullScreen = true;
  final List<SampleImage> images;
  final int start;
  final bool fullScreen;
  final ValueChanged<int>? onPageChanged;
  @override
  State<PostMedia> createState() => _PostMediaState();
}

class _PostMediaState extends State<PostMedia> {
  late int index = widget.start;
  late final pages = PageController(initialPage: index, keepPage: false);
  final imageFocus = FocusNode(debugLabel: 'Open post image');
  bool imageFocused = false;
  bool get multiple => widget.images.length > 1;

  @override
  void didUpdateWidget(PostMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (index >= widget.images.length) {
      index = widget.images.isEmpty ? 0 : widget.images.length - 1;
      if (pages.hasClients) pages.jumpToPage(index);
    }
  }

  @override
  void dispose() {
    imageFocus.dispose();
    pages.dispose();
    super.dispose();
  }

  void move(int position, {bool immediately = false}) {
    if (!pages.hasClients || position < 0 || position >= widget.images.length) {
      return;
    }
    if (immediately || MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(position);
    } else {
      pages.animateToPage(
        position,
        duration: Journal.settle,
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> openViewer() async {
    var selected = index;
    final route = MaterialPageRoute<void>(
      builder: (_) => Gallery(
        widget.images,
        start: index,
        onPageChanged: (page) => selected = page,
      ),
    );
    await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted) return;
    // The feed's scroll position can detach while the viewer covers the route.
    // Restore it only after the viewer has left the overlay.
    move(selected, immediately: true);
    if (index != selected && selected < widget.images.length) {
      setState(() => index = selected);
    }
    imageFocus.requestFocus();
  }

  Duration? lastWheelTime;
  double wheelDistance = 0;
  bool wheelAdvanced = false;
  // Some web trackpads send small wheel deltas instead of pan/zoom events.
  // Commit once per horizontal gesture, leaving vertical scrolling to the feed.
  void wheel(PointerSignalEvent signal) {
    if (signal is! PointerScrollEvent ||
        HardwareKeyboard.instance.isControlPressed) {
      return;
    }
    final delta = signal.scrollDelta.dx;
    if (delta == 0 || delta.abs() <= signal.scrollDelta.dy.abs()) return;
    GestureBinding.instance.pointerSignalResolver.register(signal, (_) {
      final previous = lastWheelTime;
      if (previous == null ||
          signal.timeStamp - previous > const Duration(milliseconds: 160) ||
          (wheelDistance != 0 && delta.sign != wheelDistance.sign)) {
        wheelDistance = 0;
        wheelAdvanced = false;
      }
      lastWheelTime = signal.timeStamp;
      wheelDistance += delta;
      if (!wheelAdvanced && wheelDistance.abs() >= 48) {
        wheelAdvanced = true;
        move(index + (delta > 0 ? 1 : -1));
      }
    });
  }

  Widget viewport() {
    if (!multiple) {
      return ImageTile(
        widget.images.single,
        background: widget.fullScreen ? Journal.sidebar : Journal.paper,
      );
    }
    final behavior = ScrollConfiguration.of(context);
    // Keep the wheel listener hit-testable while PageView ignores its page
    // children during a settling animation. Touch drags pass through to PageView.
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: pages,
          scrollBehavior: behavior.copyWith(
            dragDevices: {
              ...behavior.dragDevices,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),
          itemCount: widget.images.length,
          onPageChanged: (page) {
            setState(() => index = page);
            widget.onPageChanged?.call(page);
          },
          itemBuilder: (_, page) => ImageTile(
            widget.images[page],
            background: widget.fullScreen ? Journal.sidebar : Journal.paper,
          ),
        ),
        Listener(behavior: HitTestBehavior.translucent, onPointerSignal: wheel),
      ],
    );
  }

  Widget imageArea() {
    if (widget.fullScreen) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: viewport(),
      );
    }
    final item = widget.images[index];
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxWidth / (multiple ? 1.6 : item.ratio)).clamp(
          110.0,
          multiple ? 335.0 : 235.0,
        );
        return Semantics(
          button: true,
          image: true,
          container: true,
          excludeSemantics: true,
          focusable: true,
          focused: imageFocused,
          onFocus: imageFocus.requestFocus,
          onTap: openViewer,
          label:
              'Open image ${index + 1} of ${widget.images.length}, ${item.label}',
          child: Material(
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(5),
            child: InkWell(
              focusNode: imageFocus,
              onFocusChange: (value) => setState(() => imageFocused = value),
              onTap: openViewer,
              child: Container(
                height: height,
                foregroundDecoration: imageFocused
                    ? BoxDecoration(
                        border: Border.all(color: Journal.focus, width: 3),
                        borderRadius: BorderRadius.circular(5),
                      )
                    : null,
                child: ExcludeSemantics(child: viewport()),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) return const SizedBox.shrink();
    final full = widget.fullScreen, total = widget.images.length;
    final name = widget.images[index].label;
    final spoken = 'Image ${index + 1} of $total, $name';
    final caption = full
        ? '${index + 1} of $total · $name'
        : multiple
        ? '${index + 1}/$total  ·  $name'
        : name;
    final color = full ? Colors.white : Journal.muted;
    Widget arrow(bool next) {
      final target = index + (next ? 1 : -1);
      final enabled = target >= 0 && target < total;
      return IconButton(
        tooltip: next ? 'Next image' : 'Previous image',
        onPressed: enabled ? () => move(target) : null,
        icon: Icon(
          next ? Icons.chevron_right : Icons.chevron_left,
          color: enabled
              ? (full ? Colors.white : Journal.navy)
              : (full ? Colors.white38 : Journal.outline),
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {
        if (multiple) ...{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              move(index - 1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              move(index + 1),
        },
        if (full)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.maybePop(context),
      },
      child: Column(
        mainAxisSize: full ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Photo viewer',
                      style: Journal.type(16, color: Colors.white),
                    ),
                  ),
                  IconButton(
                    autofocus: true,
                    tooltip: 'Close photo viewer',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
          if (full) Expanded(child: imageArea()) else imageArea(),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: full ? 12 : 2,
              vertical: full ? 10 : 2,
            ),
            child: Row(
              children: [
                if (full && multiple) arrow(false),
                Expanded(
                  child: Semantics(
                    liveRegion: multiple,
                    label: spoken,
                    excludeSemantics: true,
                    child: Text(
                      caption,
                      textAlign: full ? TextAlign.center : TextAlign.start,
                      style: Journal.type(full ? 15 : 13, color: color),
                    ),
                  ),
                ),
                if (!full && multiple) arrow(false),
                if (multiple) arrow(true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Gallery extends StatelessWidget {
  const Gallery(this.images, {super.key, this.start = 0, this.onPageChanged});
  final List<SampleImage> images;
  final int start;
  final ValueChanged<int>? onPageChanged;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Journal.sidebar,
    body: SafeArea(
      child: PostMedia._viewer(
        images,
        start: start,
        onPageChanged: onPageChanged,
      ),
    ),
  );
}
