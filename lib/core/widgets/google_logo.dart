import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Pixel-perfect Google "G" logo rendered using CustomPainter.
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final center = Offset(w / 2, h / 2);
    final double radius = w * 0.44;
    final double strokeWidth = w * 0.20;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // Paints for each quadrant
    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    // Draw Google arcs
    // Red (top)
    canvas.drawArc(rect, -math.pi * 0.80, math.pi * 0.55, false, redPaint);
    // Yellow (left)
    canvas.drawArc(rect, math.pi * 0.68, math.pi * 0.52, false, yellowPaint);
    // Green (bottom)
    canvas.drawArc(rect, math.pi * 0.18, math.pi * 0.50, false, greenPaint);
    // Blue (lower-right arc)
    canvas.drawArc(rect, -math.pi * 0.25, math.pi * 0.43, false, bluePaint);

    // Blue horizontal bar in the middle
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.48, h * 0.39, w * 0.94, h * 0.61),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(barRect, barPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
