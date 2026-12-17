import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chai_preview.dart';

/// Steaming chai cup vector icon used inside the `TAP TO BREW` button.
class SteamingChaiCupIcon extends StatelessWidget {
  const SteamingChaiCupIcon({
    this.size = 30,
    super.key,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: const _SteamingChaiCupPainter(),
      ),
    );
  }
}

class _SteamingChaiCupPainter extends CustomPainter {
  const _SteamingChaiCupPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 91.0;
    canvas.save();
    canvas.scale(scale, scale);

    const outlineColor = Color(0xFF633519);
    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Handle on right.
    final handlePath = Path()
      ..moveTo(51.2, 39.8)
      ..lineTo(61.1, 39.8)
      ..cubicTo(81.0, 39.8, 75.4, 61.1, 54.0, 61.1)
      ..lineTo(48.3, 61.1);
    canvas.drawPath(handlePath, Paint()..color = AppColors.cream);
    canvas.drawPath(handlePath, strokePaint);

    // Cup body.
    final cupPath = Path()
      ..moveTo(15.6, 37.0)
      ..lineTo(65.4, 37.0)
      ..lineTo(65.4, 55.5)
      ..cubicTo(65.4, 71.1, 55.5, 81.0, 41.2, 81.0)
      ..cubicTo(27.0, 81.0, 15.6, 71.1, 15.6, 55.5)
      ..close();
    canvas.drawPath(cupPath, Paint()..color = AppColors.cream);
    canvas.drawPath(cupPath, strokePaint);

    // Tea surface ellipse.
    final teaRect = Rect.fromLTWH(15.6, 29.2, 49.8, 15.6);
    canvas.drawOval(teaRect, Paint()..color = const Color(0xFFBD7541));
    canvas.drawOval(teaRect, strokePaint);

    // Saucer base line.
    canvas.drawLine(
      const Offset(11.4, 82.5),
      const Offset(72.5, 82.5),
      strokePaint,
    );

    // Two rising steam curls.
    final steam1 = Path()
      ..moveTo(32.7, 21.3)
      ..cubicTo(24.2, 14.2, 39.8, 11.4, 32.7, 4.3);
    final steam2 = Path()
      ..moveTo(48.3, 21.3)
      ..cubicTo(39.8, 14.2, 55.5, 11.4, 48.3, 4.3);
    canvas.drawPath(steam1, strokePaint);
    canvas.drawPath(steam2, strokePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Steaming Chai Cup Icon', group: 'Stall')
Widget steamingChaiCupIconPreview() => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.saffron,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const SteamingChaiCupIcon(size: 34),
    );
