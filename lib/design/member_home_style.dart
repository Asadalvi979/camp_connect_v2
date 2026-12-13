import 'package:flutter/material.dart';

import 'journal_tokens.dart';

enum HomeSection {
  overview('Overview'),
  activity('Community activity'),
  work('Your work');

  const HomeSection(this.label);
  final String label;
}

abstract final class HomeStyle {
  static const navy = JournalTokens.primary;
  static const gold = JournalTokens.highlight;
  static const ink = JournalTokens.ink;
  static const muted = JournalTokens.muted;
  static const paper = JournalTokens.paper;
  static const card = JournalTokens.surface;
  static const line = JournalTokens.line;
  static const tint = JournalTokens.tint;
  static const logo = 'assets/images/riphah-sahiwal.png';
  static const photo = 'assets/images/home-study.webp';
  static TextStyle heading(double size, {Color color = ink}) => TextStyle(
    fontFamily: 'Liberation Serif',
    fontSize: size,
    height: 1.06,
    fontWeight: FontWeight.w400,
    letterSpacing: -size * .034,
    color: color,
  );
  static const eyebrow = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: muted,
  );
}

class CampusBrand extends StatelessWidget {
  const CampusBrand({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'CampConnect, Riphah International University, Sahiwal Campus',
    header: true,
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            HomeStyle.logo,
            width: 48,
            height: 55,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 9),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CampConnect',
                    style: HomeStyle.heading(27)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const Text(
                    'Riphah · Sahiwal Campus',
                    style: TextStyle(fontSize: 11, color: HomeStyle.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
