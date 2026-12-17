import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Vector-drawn gold coin matching the Chai Empire Paper design system.
class ChaiGoldCoinIcon extends StatelessWidget {
  const ChaiGoldCoinIcon({
    this.size = 34,
    this.opacity = 1.0,
    super.key,
  });

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final painter = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoldCoinPainter(),
      ),
    );
    if (opacity < 1.0) {
      return Opacity(opacity: opacity, child: painter);
    }
    return painter;
  }
}

class _GoldCoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 103.0;
    canvas.save();
    canvas.scale(scale, scale);

    // 3D bottom rim.
    final rimCenter = const Offset(51.5, 53.1);
    const rimRadius = 45.06;
    canvas.drawCircle(
      rimCenter,
      rimRadius,
      Paint()..color = AppColors.coinShadow,
    );
    canvas.drawCircle(
      rimCenter,
      rimRadius,
      Paint()
        ..color = AppColors.coinStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.8,
    );

    // Coin front face.
    final faceCenter = const Offset(51.5, 46.67);
    const faceRadius = 40.23;
    canvas.drawCircle(
      faceCenter,
      faceRadius,
      Paint()..color = AppColors.coinGold,
    );
    canvas.drawCircle(
      faceCenter,
      faceRadius,
      Paint()
        ..color = AppColors.coinStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.8,
    );

    // Inner highlight ring.
    canvas.drawCircle(
      faceCenter,
      30.58,
      Paint()
        ..color = AppColors.coinRing
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0,
    );

    // Center 5-point star.
    final starPath = _buildStarPath(
      center: faceCenter,
      outerRadius: 22.5,
      innerRadius: 10.2,
    );
    canvas.drawPath(starPath, Paint()..color = AppColors.coinStar);
    canvas.drawPath(
      starPath,
      Paint()
        ..color = AppColors.coinStarStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  Path _buildStarPath({
    required Offset center,
    required double outerRadius,
    required double innerRadius,
  }) {
    final path = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final angle = -math.pi / 2 + (i * math.pi / points);
      final r = i.isEven ? outerRadius : innerRadius;
      final p = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Gold Coin - Standard', group: 'Icons & Badges')
Widget chaiGoldCoinIconPreview() => const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChaiGoldCoinIcon(size: 40),
        SizedBox(width: 12),
        ChaiGoldCoinIcon(size: 24),
        SizedBox(width: 12),
        ChaiGoldCoinIcon(size: 24, opacity: 0.58),
      ],
    );
