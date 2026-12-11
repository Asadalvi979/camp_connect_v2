import 'package:flutter/material.dart';

import '../design/campus_theme.dart';

/// Candidate overrides are reachable only from the design-review entry point.
abstract final class Journal {
  static const navy = Color(0xff173a4a), sidebar = Color(0xff153544);
  static const gold = Color(0xffa66d2a), goldLight = Color(0xfff2cc88);
  static const paper = Color(0xfff7f7f2), surface = Color(0xffffffff);
  static const ink = Color(0xff192f39), muted = Color(0xff53656a);
  static const line = Color(0xffd8ded9), outline = Color(0xff73827f);
  static const selected = Color(0xff2c4d59), focus = Color(0xff966016);
  static const success = Color(0xff246749), warning = Color(0xff784f13);
  static const error = Color(0xffa13831), info = Color(0xff255771);
  static const radius = 10.0;
  static const fast = Duration(milliseconds: 120);
  static const settle = Duration(milliseconds: 180);
  static const compact = 680.0, wide = 1120.0, aside = 1280.0;
  static const readingWidth = 790.0, workspaceWidth = 1160.0;
  static TextStyle serif(double size, {Color color = ink}) => TextStyle(
    fontFamily: 'Liberation Serif',
    fontSize: size,
    height: 1.10,
    letterSpacing: -size * .023,
    color: color,
  );
  static TextStyle type(
    double size, {
    Color color = ink,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    height: 1.4,
    color: color,
    fontWeight: weight,
  );
  static ThemeData theme() {
    final base = campusTheme();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(7),
    );
    ButtonStyle button(Color foreground, {Color? background}) => ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? muted : foreground,
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) && background != null
            ? line
            : background,
      ),
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      shape: WidgetStatePropertyAll(shape),
      textStyle: WidgetStatePropertyAll(type(14, weight: FontWeight.w600)),
      side: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.focused)
            ? const BorderSide(color: focus, width: 3)
            : null,
      ),
    );
    return base.copyWith(
      scaffoldBackgroundColor: paper,
      focusColor: focus.withValues(alpha: .22),
      colorScheme: base.colorScheme.copyWith(
        primary: navy,
        secondary: gold,
        onPrimary: surface,
        surface: surface,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: outline,
        outlineVariant: line,
        error: error,
      ),
      dividerColor: line,
      textTheme: base.textTheme.copyWith(
        headlineLarge: serif(42),
        headlineSmall: serif(26),
        titleMedium: type(17, weight: FontWeight.w600),
        bodyLarge: type(16),
        bodyMedium: type(14),
        bodySmall: type(13, color: muted),
        labelLarge: type(14, weight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: button(surface, background: navy),
      ),
      textButtonTheme: TextButtonThemeData(style: button(navy)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(navy).copyWith(
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.focused) ? focus : outline,
              width: s.contains(WidgetState.focused) ? 3 : 1,
            ),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: button(navy)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: focus, width: 2),
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = Journal.surface,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(Journal.radius),
      border: Border.all(color: Journal.line),
    ),
    child: child,
  );
}

class Initials extends StatelessWidget {
  const Initials(
    this.letters, {
    super.key,
    this.color = const Color(0xffd5e5df),
    this.size = 40,
  });
  final String letters;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: Text(
        letters,
        textScaler: TextScaler.noScaling,
        style: Journal.serif(size * .43, color: Journal.navy),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({
    super.key,
    this.inverse = false,
    this.markOnly = false,
    this.showMark = true,
    this.subtitle = 'SAHIWAL CAMPUS',
  });
  final bool inverse, markOnly, showMark;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'CampConnect, Sahiwal campus, $subtitle',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMark || markOnly)
          Container(
            width: 36,
            height: 39,
            decoration: BoxDecoration(
              color: inverse ? Journal.goldLight : Journal.navy,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: inverse ? Journal.navy : Journal.goldLight,
              size: 25,
            ),
          ),
        if (!markOnly) ...[
          if (showMark) const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'CampConnect',
                  style: Journal.serif(
                    23,
                    color: inverse ? Colors.white : Journal.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: Journal.type(
                    10,
                    color: inverse ? const Color(0xffd3e0df) : Journal.muted,
                    weight: FontWeight.w600,
                  ).copyWith(letterSpacing: 1.15),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class SmallTitle extends StatelessWidget {
  const SmallTitle(this.text, {super.key, this.inverse = false});
  final String text;
  final bool inverse;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Journal.type(
      11,
      color: inverse ? const Color(0xffc5d6d6) : Journal.muted,
      weight: FontWeight.w700,
    ).copyWith(letterSpacing: 1.25),
  );
}
