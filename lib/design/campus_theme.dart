import 'package:flutter/material.dart';

/// Shared colors for navigation, actions, reading surfaces and feedback.
abstract final class CampusColors {
  static const ink = Color(0xFF241F35);
  static const primary = Color(0xFF5038B6);
  static const apricot = Color(0xFFFFD9BC);
  static const onApricot = Color(0xFF653719);
  static const positive = Color(0xFF226449);
  static const positiveBackground = Color(0xFFE3F3E9);
  static const background = Color(0xFFF8F7F3);
  static const muted = Color(0xFF655F70);
  static const line = Color(0xFFE2DFE7);
  static const tint = Color(0xFFF0ECFF);
  static const danger = Color(0xFFB42318);
  static const dangerBackground = Color(0xFFFEF0EF);
  static const warning = Color(0xFF8A5700);
  static const warningBackground = Color(0xFFFFF5DD);
}

ThemeData campusTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
  );
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
    borderSide: BorderSide(color: CampusColors.line),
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
    fontFamily: 'Inter',
    scaffoldBackgroundColor: CampusColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CampusColors.primary,
      primary: CampusColors.primary,
      primaryContainer: CampusColors.tint,
      onPrimaryContainer: CampusColors.primary,
      secondaryContainer: CampusColors.apricot,
      onSecondaryContainer: CampusColors.onApricot,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: CampusColors.ink,
      onSurfaceVariant: CampusColors.muted,
      outline: CampusColors.line,
      error: CampusColors.danger,
      errorContainer: CampusColors.dangerBackground,
    ),
    textTheme: TextTheme(
      headlineLarge: type(32, FontWeight.w600),
      headlineMedium: type(28, FontWeight.w600),
      headlineSmall: type(24, FontWeight.w600),
      titleLarge: type(22, FontWeight.w600),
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
      backgroundColor: Colors.white,
      foregroundColor: CampusColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 64,
      titleTextStyle: type(22, FontWeight.w600),
      shape: const Border(bottom: BorderSide(color: CampusColors.line)),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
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
        borderSide: const BorderSide(color: CampusColors.primary, width: 2),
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
        backgroundColor: Colors.white,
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
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: CampusColors.tint,
      height: 80,
      indicatorShape: shape,
      labelTextStyle: WidgetStateProperty.all(type(10, FontWeight.w600)),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: CampusColors.tint,
      selectedIconTheme: IconThemeData(color: CampusColors.primary),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: CampusColors.tint,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: type(12, FontWeight.w600, color: CampusColors.primary),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      constraints: BoxConstraints(maxWidth: 560),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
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
