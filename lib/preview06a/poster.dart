import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'system.dart';

/// Original event print supplied as a synthetic attachment. The geometric camera
/// is a scalable piece of post content, independent of the app's controls.
class WalkPrint extends StatelessWidget {
  const WalkPrint({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Photography Society event poster. Campus photo walk, 12 December at 9 AM, Library steps.',
    child: ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 2.60,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            return ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: ColoredBox(
                color: const Color(0xfff3d69e),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _CameraEtching()),
                    ),
                    Positioned(
                      left: w * .048,
                      top: w * .035,
                      width: w * .50,
                      child: FittedBox(
                        alignment: Alignment.topLeft,
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 280,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PHOTOGRAPHY SOCIETY',
                                style: Journal.type(
                                  11,
                                  weight: FontWeight.w700,
                                ).copyWith(letterSpacing: 2.1),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Campus\nphoto walk',
                                textScaler: TextScaler.noScaling,
                                style: Journal.serif(51).copyWith(height: .93),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '12 DEC  /  9 AM  /  LIBRARY STEPS',
                                textScaler: TextScaler.noScaling,
                                style: Journal.type(
                                  11,
                                  weight: FontWeight.w700,
                                ).copyWith(letterSpacing: 1.0),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _CameraEtching extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 680, size.height / 262);
    final bg = Paint()..color = const Color(0xffedc98a);
    c.drawCircle(const Offset(530, 148), 143, bg);
    final ink = Paint()
      ..color = Journal.navy
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.4;
    final fine = Paint()
      ..color = const Color(0xff52625b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85;
    final solid = Paint()..color = Journal.navy;
    // Parallel hatch marks give a single ink illustration its print texture.
    c.save();
    c.translate(507, 138);
    c.rotate(-.13);
    for (int i = 0; i < 12; i++) {
      c.drawLine(Offset(-130 + i * 9, 77), Offset(-95 + i * 9, 97), fine);
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-116, -49, 227, 123),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xfff4d9a8),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-116, -49, 227, 123),
        const Radius.circular(10),
      ),
      ink,
    );
    c.drawPath(
      Path()
        ..moveTo(-55, -49)
        ..lineTo(-41, -72)
        ..lineTo(24, -72)
        ..lineTo(39, -49),
      ink,
    );
    c.drawRect(const Rect.fromLTWH(-99, -60, 28, 11), ink);
    c.drawLine(const Offset(-113, -25), const Offset(109, -25), ink);
    c.drawRect(const Rect.fromLTWH(67, -43, 24, 11), ink);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-115, -15, 37, 83),
        const Radius.circular(6),
      ),
      solid,
    );
    for (int j = 0; j < 10; j++) {
      c.drawLine(
        Offset(-111, -10 + j * 8),
        Offset(-83, -10 + j * 8),
        Paint()
          ..color = const Color(0xff8c9985)
          ..strokeWidth = .75,
      );
    }
    for (final r in [59.0, 54, 48, 39, 32, 24]) {
      c.drawCircle(const Offset(9, 14), r.toDouble(), r == 54 ? ink : fine);
    }
    for (int i = 0; i < 80; i++) {
      final a = i * math.pi / 40;
      c.drawLine(
        Offset(9 + 51 * math.cos(a), 14 + 51 * math.sin(a)),
        Offset(9 + 54 * math.cos(a), 14 + 54 * math.sin(a)),
        fine,
      );
    }
    for (int i = 0; i < 6; i++) {
      c.save();
      c.translate(9, 14);
      c.rotate(i * math.pi / 3);
      c.drawLine(const Offset(0, -30), const Offset(16, 5), ink);
      c.restore();
    }
    c.drawCircle(const Offset(86, 50), 4, ink);
    c.restore();
    for (final p in [const Offset(360, 25), const Offset(650, 227)]) {
      c.drawLine(p - const Offset(6, 0), p + const Offset(6, 0), fine);
      c.drawLine(p - const Offset(0, 6), p + const Offset(0, 6), fine);
    }
  }

  @override
  bool shouldRepaint(_CameraEtching oldDelegate) => false;
}
