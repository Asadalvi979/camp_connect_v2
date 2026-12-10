import 'package:flutter/material.dart';

import '../design/member_home_style.dart';

/// The calendar stamp is shown only for a dated session.
class HomeFeatureCard extends StatelessWidget {
  const HomeFeatureCard({
    super.key,
    required this.label,
    required this.title,
    required this.detail,
    required this.action,
    required this.onPressed,
    this.date,
  });
  final String label, title, detail, action;
  final VoidCallback onPressed;
  final DateTime? date;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final compact = width < 450;
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
      final photoWidth = largeText && compact
          ? 0.0
          : width * (compact ? .28 : .35);
      final padding = compact ? 18.0 : 30.0;
      return Material(
        color: HomeStyle.navy,
        borderRadius: BorderRadius.circular(9),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (photoWidth > 0)
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: photoWidth,
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        HomeStyle.photo,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -.2),
                      ),
                      if (date case final day?)
                        Positioned(
                          right: 8,
                          bottom: 10,
                          child: _CalendarStamp(day),
                        ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(right: photoWidth),
              child: Container(
                width: double.infinity,
                alignment: Alignment.centerLeft,
                constraints: BoxConstraints(minHeight: compact ? 196 : 238),
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: HomeStyle.eyebrow.copyWith(color: HomeStyle.gold),
                    ),
                    const SizedBox(height: 9),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: HomeStyle.heading(
                          compact ? 29 : 42,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: Color(0xffe0ebec),
                          fontSize: 14,
                          height: 1.42,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onPressed,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward, size: 17),
                      label: Text(action),
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeStyle.gold,
                        foregroundColor: HomeStyle.ink,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _CalendarStamp extends StatelessWidget {
  const _CalendarStamp(this.date);
  final DateTime date;
  static const months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
    decoration: const BoxDecoration(
      color: HomeStyle.card,
      border: Border(top: BorderSide(color: HomeStyle.gold, width: 3)),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(months[date.month - 1], style: HomeStyle.eyebrow),
          Text('${date.day}', style: HomeStyle.heading(28)),
        ],
      ),
    ),
  );
}
