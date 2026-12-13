import 'package:flutter/material.dart';

/// Academic Journal tokens shared by authenticated and public application routes.
abstract final class JournalTokens {
  static const primary = Color(0xff173a4a), accent = Color(0xffa66d2a);
  static const sidebar = Color(0xff153544), selected = Color(0xff2c4d59);
  static const highlight = Color(0xfff2cc88), focus = Color(0xff966016);
  static const paper = Color(0xfff7f7f2), surface = Colors.white;
  static const ink = Color(0xff192f39), muted = Color(0xff53656a);
  static const line = Color(0xffd8ded9), outline = Color(0xff73827f);
  static const tint = Color(0xffe6ede9), success = Color(0xff246749);
  static const warning = Color(0xff784f13), error = Color(0xffa13831);
  static const info = Color(0xff255771);
  static const compact = 680.0, wide = 1120.0, aside = 1280.0;
  static const rail = 72.0, sidebarWidth = 218.0, adminSidebarWidth = 280.0;
  static const readingWidth = 790.0, workspaceWidth = 1160.0;
  static const gap = 8.0, inset = 16.0, sectionGap = 24.0;
  static const radius = 10.0, controlRadius = 7.0, target = 48.0;
  static const settle = Duration(milliseconds: 180);
  static const curve = Curves.easeOutCubic;
}
