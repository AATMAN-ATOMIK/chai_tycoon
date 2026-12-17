import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chai_preview.dart';

/// Illustrated global franchise banner showing Mumbai, London, and New York
/// stalls beneath a glowing golden crown chai cup.
class FranchiseHeroIllustration extends StatelessWidget {
  const FranchiseHeroIllustration({
    this.highestStallIndex = 0,
    this.height = 142,
    super.key,
  });

  final int highestStallIndex;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF6E3C0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warmBorder, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _FranchiseHeroPainter(highestStallIndex),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CityChip(label: 'MUMBAI'),
                  _CityChip(label: 'LONDON'),
                  _CityChip(label: 'NEW YORK'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityChip extends StatelessWidget {
  const _CityChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.softBorder, width: 1),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
          color: AppColors.deepBrown,
        ),
      ),
    );
  }
}

class _FranchiseHeroPainter extends CustomPainter {
  const _FranchiseHeroPainter(this.highestStallIndex);

  final int highestStallIndex;
  static const Color _ink = Color(0xFF4A2A15);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 360.0;
    final sy = size.height / 142.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Concentric warm glow rings at top-center.
    const center = Offset(180, 48);
    canvas.drawCircle(center, 86, Paint()..color = const Color(0xFFFAECBE));
    canvas.drawCircle(center, 58, Paint()..color = const Color(0xFFFDF3D1));
    canvas.drawCircle(center, 38, Paint()..color = const Color(0xFFFFF8E2));

    // Faint skyline silhouettes.
    final skyPaint = Paint()..color = const Color(0xFFEBD2A4);
    for (final rect in const [
      Rect.fromLTWH(16, 68, 22, 46),
      Rect.fromLTWH(42, 56, 20, 58),
      Rect.fromLTWH(98, 66, 28, 48),
      Rect.fromLTWH(134, 58, 24, 56),
      Rect.fromLTWH(212, 62, 26, 52),
      Rect.fromLTWH(246, 52, 22, 62),
      Rect.fromLTWH(316, 64, 24, 50),
    ]) {
      canvas.drawRect(rect, skyPaint);
    }

    // Ground strip.
    canvas.drawRect(
      const Rect.fromLTWH(0, 112, 360, 30),
      Paint()..color = const Color(0xFFE4C693),
    );

    // Dashed connecting arc between stalls.
    _drawDashedArc(canvas, const Offset(62, 92), const Offset(180, 88));
    _drawDashedArc(canvas, const Offset(180, 88), const Offset(298, 92));

    // Glowing golden cup + royal crown at center top.
    _drawCrownCup(canvas, center);

    // Three city stalls.
    _drawMiniCityStall(
      canvas,
      centerX: 60,
      baseY: 114,
      awningAlt: AppColors.saffron,
      unlocked: highestStallIndex >= 0,
      landmark: _CityLandmark.dome,
    );
    _drawMiniCityStall(
      canvas,
      centerX: 180,
      baseY: 114,
      awningAlt: const Color(0xFF367A75),
      unlocked: highestStallIndex >= 1,
      landmark: _CityLandmark.clockTower,
    );
    _drawMiniCityStall(
      canvas,
      centerX: 300,
      baseY: 114,
      awningAlt: AppColors.purple,
      unlocked: highestStallIndex >= 2,
      landmark: _CityLandmark.spire,
    );

    canvas.restore();
  }

  void _drawDashedArc(Canvas canvas, Offset start, Offset end) {
    final paint = Paint()
      ..color = const Color(0xFFD59B3E)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const steps = 10;
    for (var i = 0; i < steps; i += 2) {
      final t1 = i / steps;
      final t2 = (i + 1) / steps;
      final p1 = _quadPoint(start, end, t1);
      final p2 = _quadPoint(start, end, t2);
      canvas.drawLine(p1, p2, paint);
    }
  }

  Offset _quadPoint(Offset a, Offset b, double t) {
    final ctrl = Offset((a.dx + b.dx) / 2, math.min(a.dy, b.dy) - 10);
    final mt = 1 - t;
    return Offset(
      mt * mt * a.dx + 2 * mt * t * ctrl.dx + t * t * b.dx,
      mt * mt * a.dy + 2 * mt * t * ctrl.dy + t * t * b.dy,
    );
  }

  void _drawCrownCup(Canvas canvas, Offset center) {
    final stroke = _stroke(1.8);

    // Crown above cup.
    final crown = Path()
      ..moveTo(center.dx - 13, center.dy - 20)
      ..lineTo(center.dx - 15, center.dy - 31)
      ..lineTo(center.dx - 6, center.dy - 25)
      ..lineTo(center.dx, center.dy - 34)
      ..lineTo(center.dx + 6, center.dy - 25)
      ..lineTo(center.dx + 15, center.dy - 31)
      ..lineTo(center.dx + 13, center.dy - 20)
      ..close();
    canvas.drawPath(crown, Paint()..color = AppColors.coinGold);
    canvas.drawPath(crown, stroke);

    // Saucer.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 14),
        width: 44,
        height: 10,
      ),
      Paint()..color = AppColors.saffron,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 14),
        width: 44,
        height: 10,
      ),
      stroke,
    );

    // Cup handle.
    canvas.drawArc(
      Rect.fromLTWH(center.dx + 12, center.dy - 9, 12, 14),
      -1.3,
      2.6,
      false,
      stroke,
    );

    // Cup body.
    final cup = Path()
      ..moveTo(center.dx - 17, center.dy - 14)
      ..lineTo(center.dx + 17, center.dy - 14)
      ..cubicTo(
        center.dx + 17,
        center.dy + 6,
        center.dx + 9,
        center.dy + 12,
        center.dx,
        center.dy + 12,
      )
      ..cubicTo(
        center.dx - 9,
        center.dy + 12,
        center.dx - 17,
        center.dy + 6,
        center.dx - 17,
        center.dy - 14,
      )
      ..close();
    canvas.drawPath(cup, Paint()..color = AppColors.coinGold);
    canvas.drawPath(cup, stroke);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - 14),
        width: 34,
        height: 8,
      ),
      Paint()..color = const Color(0xFFB56E39),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - 14),
        width: 34,
        height: 8,
      ),
      stroke,
    );
  }

  void _drawMiniCityStall(
    Canvas canvas, {
    required double centerX,
    required double baseY,
    required Color awningAlt,
    required bool unlocked,
    required _CityLandmark landmark,
  }) {
    final stroke = _stroke(1.6);

    // Landmark silhouette behind stall.
    final lmPaint = Paint()
      ..color = unlocked ? const Color(0xFFCFA774) : const Color(0xFFD8BE94);
    switch (landmark) {
      case _CityLandmark.dome:
        canvas.drawCircle(Offset(centerX, baseY - 26), 12, lmPaint);
        canvas.drawCircle(Offset(centerX, baseY - 26), 12, stroke);
      case _CityLandmark.clockTower:
        canvas.drawRect(
          Rect.fromLTWH(centerX - 6, baseY - 40, 12, 24),
          lmPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(centerX - 6, baseY - 40, 12, 24),
          stroke,
        );
        canvas.drawCircle(
          Offset(centerX, baseY - 33),
          3,
          Paint()..color = AppColors.cream,
        );
      case _CityLandmark.spire:
        canvas.drawRect(
          Rect.fromLTWH(centerX - 8, baseY - 36, 16, 20),
          lmPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(centerX - 8, baseY - 36, 16, 20),
          stroke,
        );
        canvas.drawLine(
          Offset(centerX, baseY - 44),
          Offset(centerX, baseY - 36),
          stroke,
        );
    }

    // Stall posts.
    canvas.drawLine(
      Offset(centerX - 15, baseY - 19),
      Offset(centerX - 15, baseY - 10),
      stroke,
    );
    canvas.drawLine(
      Offset(centerX + 15, baseY - 19),
      Offset(centerX + 15, baseY - 10),
      stroke,
    );

    // Awning.
    final awning = Path()
      ..moveTo(centerX - 20, baseY - 19)
      ..lineTo(centerX - 15, baseY - 27)
      ..lineTo(centerX + 15, baseY - 27)
      ..lineTo(centerX + 20, baseY - 19)
      ..close();
    canvas.drawPath(awning, Paint()..color = awningAlt);
    canvas.drawPath(awning, stroke);

    // Cart body.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX - 16, baseY - 11, 32, 11),
      const Radius.circular(2),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFB56A39));
    canvas.drawRRect(body, stroke);

    // Wheels.
    for (final wx in [centerX - 10, centerX + 10]) {
      canvas.drawCircle(Offset(wx, baseY + 1), 3.5, Paint()..color = _ink);
    }
  }

  Paint _stroke(double width) => Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant _FranchiseHeroPainter oldDelegate) =>
      oldDelegate.highestStallIndex != highestStallIndex;
}

enum _CityLandmark { dome, clockTower, spire }

@ChaiPreview(name: 'Franchise Hero Illustration', group: 'Franchise')
Widget franchiseHeroIllustrationPreview() => const SizedBox(
      width: 340,
      child: FranchiseHeroIllustration(highestStallIndex: 1),
    );
