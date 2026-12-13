import 'package:flutter/material.dart';

import 'member_home_style.dart';
import 'journal_tokens.dart';

/// Shared colors for navigation, actions, reading surfaces and feedback.
abstract final class CampusColors {
  static const ink = HomeStyle.ink;
  static const primary = HomeStyle.navy;
  static const apricot = HomeStyle.gold;
  static const onApricot = Color(0xFF653719);
  static const surface = HomeStyle.card;
  static const positive = JournalTokens.success;
  static const positiveBackground = Color(0xFFE3F3E9);
  static const background = HomeStyle.paper;
  static const muted = HomeStyle.muted;
  static const line = HomeStyle.line;
  static const tint = HomeStyle.tint;
  static const danger = JournalTokens.error;
  static const dangerBackground = Color(0xFFFEF0EF);
  static const warning = JournalTokens.warning;
  static const warningBackground = Color(0xFFFFF5DD);
}

ThemeData campusTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(
      Radius.circular(JournalTokens.controlRadius),
    ),
  );
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
    borderSide: BorderSide(color: JournalTokens.outline),
  );
  TextStyle type(double size, FontWeight weight, {Color? color}) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    height: 1.45,
    color: color ?? CampusColors.ink,
  );
  return ThemeData(
    useMaterial3: true,
    focusColor: JournalTokens.focus.withValues(alpha: .22),
    fontFamily: 'Inter',
    scaffoldBackgroundColor: CampusColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CampusColors.primary,
      primary: CampusColors.primary,
      primaryContainer: CampusColors.tint,
      onPrimaryContainer: CampusColors.primary,
      secondary: JournalTokens.accent,
      onSecondary: Colors.black,
      secondaryContainer: CampusColors.apricot,
      onSecondaryContainer: CampusColors.onApricot,
      onPrimary: Colors.white,
      surface: CampusColors.surface,
      onSurface: CampusColors.ink,
      onSurfaceVariant: CampusColors.muted,
      outline: JournalTokens.outline,
      outlineVariant: JournalTokens.line,
      error: CampusColors.danger,
      errorContainer: CampusColors.dangerBackground,
    ),
    textTheme: TextTheme(
      headlineLarge: HomeStyle.heading(38),
      headlineMedium: HomeStyle.heading(32),
      headlineSmall: HomeStyle.heading(27),
      titleLarge: HomeStyle.heading(23),
      titleMedium: type(18, FontWeight.w600),
      titleSmall: type(14, FontWeight.w600),
      bodyLarge: type(16, FontWeight.w400),
      bodyMedium: type(14, FontWeight.w400),
      bodySmall: type(12, FontWeight.w400, color: CampusColors.muted),
      labelLarge: type(14, FontWeight.w600),
      labelMedium: type(12, FontWeight.w600),
      labelSmall: type(11, FontWeight.w500),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: CampusColors.surface,
      foregroundColor: CampusColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      titleTextStyle: HomeStyle.heading(25),
      shape: const Border(bottom: BorderSide(color: CampusColors.line)),
    ),
    cardTheme: const CardThemeData(
      color: CampusColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        side: BorderSide(color: CampusColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: JournalTokens.focus, width: 2),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: CampusColors.danger),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: CampusColors.danger, width: 2),
      ),
      disabledBorder: border,
      hintStyle: type(14, FontWeight.w400, color: CampusColors.muted),
      labelStyle: type(13, FontWeight.w500),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: shape,
        textStyle: type(14, FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        backgroundColor: CampusColors.surface,
        side: const BorderSide(color: CampusColors.line),
        shape: shape,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: type(14, FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: shape,
        textStyle: type(13, FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    dividerTheme: const DividerThemeData(
      color: CampusColors.line,
      thickness: 1,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: CampusColors.primary,
      selectedColor: CampusColors.primary,
      selectedTileColor: CampusColors.tint,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: CampusColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: CampusColors.tint,
      height: 80,
      indicatorShape: shape,
      labelTextStyle: WidgetStateProperty.all(type(10, FontWeight.w600)),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: CampusColors.surface,
      indicatorColor: CampusColors.tint,
      selectedIconTheme: IconThemeData(color: CampusColors.primary),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: CampusColors.surface,
      selectedColor: CampusColors.tint,
      side: BorderSide.none,
      shape: shape,
      labelStyle: type(12, FontWeight.w600, color: CampusColors.primary),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: CampusColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      constraints: BoxConstraints(maxWidth: 560),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: CampusColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CampusColors.ink,
      behavior: SnackBarBehavior.floating,
      shape: shape,
      contentTextStyle: type(14, FontWeight.w400, color: Colors.white),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: CampusColors.primary,
    ),
  );
}
