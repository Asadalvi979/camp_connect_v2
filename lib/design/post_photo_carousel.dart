import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'journal_tokens.dart';

/// The caller supplies its ordered images and retains ownership of media access.
class PostPhotoCarousel extends StatefulWidget {
  const PostPhotoCarousel({
    super.key,
    required this.count,
    required this.itemBuilder,
    this.singleAspectRatio,
    this.description,
    this.onRemove,
    this.onMoveEarlier,
    this.allowViewer = true,
  }) : start = 0,
       fullScreen = false,
       onPageChanged = null;
  const PostPhotoCarousel._viewer({
    required this.count,
    required this.itemBuilder,
    required this.start,
    required this.onPageChanged,
    this.description,
  }) : singleAspectRatio = null,
       fullScreen = true,
       allowViewer = false,
       onRemove = null,
       onMoveEarlier = null;
  final double? singleAspectRatio;
  final int count, start;
  final IndexedWidgetBuilder itemBuilder;
  final String Function(int)? description;
  final ValueChanged<int>? onRemove, onMoveEarlier, onPageChanged;
  final bool fullScreen, allowViewer;
  @override
  State<PostPhotoCarousel> createState() => _PostPhotoCarouselState();
}

class _PostPhotoCarouselState extends State<PostPhotoCarousel> {
  late int index = widget.start;
  late final pages = PageController(initialPage: index, keepPage: false);
  final imageFocus = FocusNode(debugLabel: 'Open post image');
  bool imageFocused = false;
  Route<void>? viewer;

  void dismissViewer() {
    final route = viewer;
    viewer = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  bool get multiple => widget.count > 1;

  @override
  void didUpdateWidget(PostPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.allowViewer || widget.count != oldWidget.count) dismissViewer();
    if (index >= widget.count) {
      index = widget.count == 0 ? 0 : widget.count - 1;
      if (pages.hasClients) pages.jumpToPage(index);
    }
  }

  @override
  void dispose() {
    dismissViewer();
    imageFocus.dispose();
    pages.dispose();
    super.dispose();
  }

  void move(int position, {bool immediately = false}) {
    if (!pages.hasClients || position < 0 || position >= widget.count) {
      return;
    }
    if (immediately || MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(position);
    } else {
      pages.animateToPage(
        position,
        duration: JournalTokens.settle,
        curve: JournalTokens.curve,
      );
    }
  }

  Future<void> openViewer() async {
    if (viewer != null || !widget.allowViewer) return;
    var selected = index;
    final source = widget;
    final route = PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, _, _) => Scaffold(
        backgroundColor: JournalTokens.sidebar,
        body: SafeArea(
          child: PostPhotoCarousel._viewer(
            count: source.count,
            itemBuilder: source.itemBuilder,
            description: source.description,
            start: selected,
            onPageChanged: (page) => selected = page,
          ),
        ),
      ),
    );
    viewer = route;
    await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted || viewer != route) return;
    viewer = null;
    // The feed's scroll position can detach while the viewer covers the route.
    // Restore it only after the viewer has left the overlay.
    move(selected, immediately: true);
    if (index != selected && selected < widget.count) {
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

  String description(int page) {
    final value = widget.description?.call(page);
    return value == null || value.isEmpty ? '' : ', $value';
  }

  Widget viewport() {
    if (!multiple) {
      return widget.itemBuilder(context, 0);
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
          itemCount: widget.count,
          onPageChanged: (page) {
            setState(() => index = page);
            widget.onPageChanged?.call(page);
          },
          itemBuilder: widget.itemBuilder,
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

    return LayoutBuilder(
      builder: (context, box) {
        final height =
            (box.maxWidth / (multiple ? 1.6 : widget.singleAspectRatio ?? 1.6))
                .clamp(140.0, 335.0);
        return Semantics(
          button: widget.allowViewer,
          image: true,
          container: true,
          focusable: widget.allowViewer,
          focused: imageFocused,
          onFocus: imageFocus.requestFocus,
          onTap: widget.allowViewer ? openViewer : null,
          label:
              '${widget.allowViewer ? 'Open image' : 'Image'} ${index + 1} of ${widget.count}${description(index)}',
          child: Material(
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(5),
            child: InkWell(
              focusNode: imageFocus,
              onFocusChange: (value) => setState(() => imageFocused = value),
              onTap: widget.allowViewer ? openViewer : null,
              child: Container(
                height: height,
                foregroundDecoration: imageFocused
                    ? BoxDecoration(
                        border: Border.all(
                          color: JournalTokens.focus,
                          width: 3,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      )
                    : null,
                child: viewport(),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.count == 0) return const SizedBox.shrink();
    final full = widget.fullScreen, total = widget.count;
    final name = description(index);
    final spoken = 'Image ${index + 1} of $total$name';
    final caption = '${index + 1} / $total';
    final color = full ? Colors.white : JournalTokens.muted;
    Widget arrow(bool next) {
      final target = index + (next ? 1 : -1);
      final enabled = target >= 0 && target < total;
      return IconButton(
        tooltip: next ? 'Next photo' : 'Previous photo',
        onPressed: enabled ? () => move(target) : null,
        icon: Icon(
          next ? Icons.chevron_right : Icons.chevron_left,
          color: enabled
              ? (full ? Colors.white : JournalTokens.primary)
              : (full ? Colors.white38 : JournalTokens.outline),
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
                      style: const TextStyle(fontSize: 16, color: Colors.white),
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
          if (full || multiple || widget.onRemove != null)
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
                        multiple || full ? caption : '',
                        textAlign: full ? TextAlign.center : TextAlign.start,
                        style: TextStyle(
                          fontSize: full ? 15 : 13,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                  if (!full && multiple) arrow(false),
                  if (multiple) arrow(true),
                  if (!full && multiple && widget.onMoveEarlier != null)
                    IconButton(
                      tooltip: 'Move photo earlier',
                      icon: const Icon(Icons.arrow_back_outlined),
                      onPressed: index == 0
                          ? null
                          : () {
                              widget.onMoveEarlier!(index);
                              move(index - 1, immediately: true);
                            },
                    ),
                  if (!full && widget.onRemove != null)
                    IconButton(
                      tooltip: 'Remove photo',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => widget.onRemove!(index),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
