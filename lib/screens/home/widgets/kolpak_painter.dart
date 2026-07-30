import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

/// Simple outline dome/bell ("колпак") shape: an arched top, a base line and
/// a small knob, matching the app's launcher glyph.
///
/// Always painted with a fully opaque solid stroke — no gradients, no
/// [Paint.color] alpha, no blur/mask filters — so it reads as a crisp line
/// rather than a soft glow, regardless of the ambient glow effects layered
/// around it elsewhere (e.g. the power button's own halo).
class KolpakPainter extends CustomPainter {
  const KolpakPainter({this.color = AppColors.accent, this.strokeWidth = 6});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final domeWidth = size.width * 0.86;
    final domeHeight = size.height * 0.62;
    final cx = size.width / 2;
    final cy = size.height * 0.62;

    final domeRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: domeWidth,
      height: domeHeight * 2,
    );

    final arcPath = Path()
      ..addArc(domeRect, 3.14159, 3.14159); // 180deg -> 360deg, top half

    canvas.drawPath(arcPath, paint);

    final baseY = cy;
    canvas.drawLine(
      Offset(cx - domeWidth / 2 - size.width * 0.03, baseY),
      Offset(cx + domeWidth / 2 + size.width * 0.03, baseY),
      paint,
    );

    final knobRadius = size.width * 0.035;
    final knobY = cy - domeHeight - knobRadius;
    canvas.drawLine(Offset(cx, cy - domeHeight), Offset(cx, knobY), paint);
    canvas.drawCircle(
      Offset(cx, knobY),
      knobRadius,
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant KolpakPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

class Kolpak extends StatelessWidget {
  const Kolpak({super.key, this.size = 240, this.color = AppColors.accent});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: KolpakPainter(color: color, strokeWidth: size * 0.022),
      ),
    );
  }
}
