import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Illustrated dark-pine gift box with warm gold ribbon, bow, glow, and sparkles.
class GiftBoxIllustration extends StatelessWidget {
  final double size;

  const GiftBoxIllustration({super.key, this.size = 160});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GiftBoxPainter(),
      ),
    );
  }
}

class _GiftBoxPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 160.0;
    final sy = size.height / 160.0;

    // 1. Subtle Warm Gold Glow
    final glowCenter = Offset(80 * sx, 84 * sy);
    final glowRadius = 72 * sx;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.warmGold.withValues(alpha: 0.32),
          AppColors.warmGold.withValues(alpha: 0.10),
          AppColors.warmGold.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawCircle(glowCenter, glowRadius, glowPaint);

    // 2. Gift Box Base (Dark Pine)
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(34 * sx, 66 * sy, 92 * sx, 66 * sy),
      Radius.circular(10 * sx),
    );
    canvas.drawRRect(baseRect, Paint()..color = AppColors.darkPine);

    // Subtle Pine Shadow under lid
    canvas.drawRect(
      Rect.fromLTWH(34 * sx, 66 * sy, 92 * sx, 10 * sy),
      Paint()..color = const Color(0xFF0D1F1A).withValues(alpha: 0.45),
    );

    // 3. Gift Box Lid
    final lidRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(28 * sx, 48 * sy, 104 * sx, 22 * sy),
      Radius.circular(7 * sx),
    );
    canvas.drawRRect(lidRect, Paint()..color = AppColors.darkPineLid);
    canvas.drawRRect(
      lidRect,
      Paint()
        ..color = AppColors.darkPine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * sx,
    );

    // 4. Warm Gold Ribbons
    final goldPaint = Paint()..color = AppColors.warmGold;
    canvas.drawRect(Rect.fromLTWH(72 * sx, 48 * sy, 16 * sx, 84 * sy), goldPaint);
    canvas.drawRect(Rect.fromLTWH(34 * sx, 92 * sy, 92 * sx, 14 * sy), goldPaint);

    // 5. Warm Gold Bow
    final bowStroke = Paint()
      ..color = AppColors.goldStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * sx;

    final leftBow = Path()
      ..moveTo(80 * sx, 48 * sy)
      ..cubicTo(68 * sx, 30 * sy, 48 * sx, 30 * sy, 50 * sx, 44 * sy)
      ..cubicTo(52 * sx, 52 * sy, 68 * sx, 50 * sy, 80 * sx, 48 * sy)
      ..close();
    canvas.drawPath(leftBow, goldPaint);
    canvas.drawPath(leftBow, bowStroke);

    final rightBow = Path()
      ..moveTo(80 * sx, 48 * sy)
      ..cubicTo(92 * sx, 30 * sy, 112 * sx, 30 * sy, 110 * sx, 44 * sy)
      ..cubicTo(108 * sx, 52 * sy, 92 * sx, 50 * sy, 80 * sx, 48 * sy)
      ..close();
    canvas.drawPath(rightBow, goldPaint);
    canvas.drawPath(rightBow, bowStroke);

    final knotCenter = Offset(80 * sx, 48 * sy);
    canvas.drawCircle(
      knotCenter,
      6 * sx,
      Paint()..color = AppColors.goldHighlight,
    );
    canvas.drawCircle(knotCenter, 6 * sx, bowStroke);

    // 6. Tiny Festive Sparkles
    canvas.drawCircle(
      Offset(24 * sx, 44 * sy),
      2.5 * sx,
      Paint()..color = AppColors.warmGold.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(136 * sx, 52 * sy),
      2.0 * sx,
      Paint()..color = AppColors.warmGold.withValues(alpha: 0.75),
    );
    canvas.drawCircle(
      Offset(132 * sx, 120 * sy),
      2.5 * sx,
      Paint()..color = AppColors.warmGold.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
