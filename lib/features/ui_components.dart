import '../design/campus_theme.dart';
export '../design/campus_theme.dart';

import 'package:flutter/material.dart';

const campusPrimary = CampusColors.primary;
const campusMuted = CampusColors.muted;

class MemberAvatar extends StatelessWidget {
  const MemberAvatar(
    this.name, {
    super.key,
    this.radius = 22,
    this.backgroundColor = CampusColors.tint,
    this.foregroundColor = campusPrimary,
  });
  final Color backgroundColor, foregroundColor;
  final String name;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2);
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: Text(
        parts.map((p) => p.characters.first).join().toUpperCase(),
        style: TextStyle(
          color: foregroundColor,
          fontSize: radius * .55,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) {
    final value = label.toLowerCase();
    final danger = [
      'rejected',
      'suspended',
      'deactivated',
      'blocked',
      'removed',
      'failed',
    ].any(value.contains);
    final warning = [
      'pending',
      'review',
      'information',
      'closed',
      'unavailable',
    ].any(value.contains);
    final positive = const [
      'active',
      'published',
      'accepted',
      'joined',
      'confirmed',
      'completed',
      'approved',
    ].contains(value);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: danger
            ? CampusColors.dangerBackground
            : warning
            ? CampusColors.warningBackground
            : positive
            ? CampusColors.positiveBackground
            : CampusColors.tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: danger
              ? CampusColors.danger
              : warning
              ? CampusColors.warning
              : positive
              ? CampusColors.positive
              : campusPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              subtitle!,
              style: const TextStyle(color: campusMuted, height: 1.5),
            ),
          ),
      ],
    );
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 18),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: campusPrimary, width: 2)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (action == null) return label;
          if (box.maxWidth < 440 * MediaQuery.textScalerOf(context).scale(1)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, const SizedBox(height: 10), action!],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: label),
              const SizedBox(width: 12),
              action!,
            ],
          );
        },
      ),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.forum_outlined,
  });
  final String title, message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Icon(icon, size: 34, color: campusPrimary),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: campusMuted),
          ),
        ],
      ),
    ),
  );
}

String campusTime(dynamic timestamp) {
  if (timestamp == null) return '';
  final d = (timestamp as DateTime).toLocal();
  return '${d.day}/${d.month} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

enum NoticeTone { info, success, warning, error }

class CampusNotice extends StatelessWidget {
  const CampusNotice(
    this.message, {
    super.key,
    this.tone = NoticeTone.info,
    this.action,
  });
  final String message;
  final NoticeTone tone;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final danger = tone == NoticeTone.error;
    final warning = tone == NoticeTone.warning;
    final foreground = danger
        ? CampusColors.danger
        : warning
        ? CampusColors.warning
        : campusPrimary;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: danger
              ? CampusColors.dangerBackground
              : warning
              ? CampusColors.warningBackground
              : CampusColors.tint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              danger
                  ? Icons.error_outline
                  : warning
                  ? Icons.info_outline
                  : tone == NoticeTone.success
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              color: foreground,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(color: foreground, height: 1.5),
                  ),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Natural-height cards: text scaling and long backend content never clip.
class CampusGrid extends StatelessWidget {
  const CampusGrid({super.key, required this.children, this.minWidth = 340});
  final List<Widget> children;
  final double minWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= minWidth * 2 + 20 ? 2 : 1;
      final width = (c.maxWidth - (columns - 1) * 20) / columns;
      return Wrap(
        spacing: 20,
        runSpacing: 4,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

/// Layout-shaped placeholders with a single paint-only animation per group.
/// Motion stops when hidden and follows the device's reduced-motion preference.
class CampusLoading extends StatefulWidget {
  const CampusLoading({
    super.key,
    this.label = 'Loading your campus…',
    this.rows = 3,
  });
  final String label;
  final int rows;
  @override
  State<CampusLoading> createState() => _CampusLoadingState();
}

class _CampusLoadingState extends State<CampusLoading>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      controller.stop();
      controller.value = 0.5;
    } else {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Widget bar(double width, double height) => FractionallySizedBox(
    widthFactor: width,
    alignment: Alignment.centerLeft,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: CampusColors.line,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              RepaintBoundary(
                child: FadeTransition(
                  opacity: Tween<double>(
                    begin: 0.45,
                    end: 0.9,
                  ).animate(controller),
                  child: Column(
                    children: [
                      for (var i = 0; i < widget.rows; i++)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            border: Border.all(color: CampusColors.line),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CircleAvatar(
                                radius: 20,
                                backgroundColor: CampusColors.line,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    bar(0.55, 14),
                                    const SizedBox(height: 12),
                                    bar(0.92, 10),
                                    const SizedBox(height: 8),
                                    bar(0.72, 10),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class WebAdminNotice extends StatelessWidget {
  const WebAdminNotice({super.key, required this.onLogout});
  final VoidCallback onLogout;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CampConnect')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.desktop_windows_outlined,
                size: 48,
                color: campusPrimary,
              ),
              const SizedBox(height: 24),
              Text(
                'Use the web administration area',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              const Text(
                'Sign in to CampConnect in a web browser to manage your campus. Administrative screens are available on the web only.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(onPressed: onLogout, child: const Text('Log out')),
            ],
          ),
        ),
      ),
    ),
  );
}

class CampusColumns extends StatelessWidget {
  const CampusColumns({super.key, required this.primary, required this.aside});
  final Widget primary, aside;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxWidth < 1040
        ? primary
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: primary),
              const SizedBox(width: 24),
              SizedBox(width: 376, child: aside),
            ],
          ),
  );
}
