import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chai_preview.dart';

/// Illustrated Chai Empire street cart with warm halo, quiet skyline,
/// smiling chaiwala, kettle, cutting chai glasses, and striped awning.
class ChaiCartIllustration extends StatelessWidget {
  const ChaiCartIllustration({
    this.width = 310,
    this.height = 250,
    super.key,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: const _ChaiCartPainter(),
      ),
    );
  }
}

class _ChaiCartPainter extends CustomPainter {
  const _ChaiCartPainter();

  static const Color _outline = Color(0xFF4A2A15);
  static const Color _woodLight = Color(0xFFC57D44);
  static const Color _woodMid = Color(0xFFB36835);
  static const Color _woodDark = Color(0xFF8B4C24);
  static const Color _teal = Color(0xFF367A75);
  static const Color _kettleBlue = Color(0xFF91BCCB);
  static const Color _kettleShade = Color(0xFF729EB0);
  static const Color _terracotta = Color(0xFFD65E3D);

  @override
  void paint(Canvas canvas, Size size) {
    // Design coordinate space: 360 x 290.
    final sx = size.width / 360.0;
    final sy = size.height / 290.0;
    final scale = math.min(sx, sy);

    canvas.save();
    canvas.translate(
      (size.width - 360.0 * scale) / 2,
      (size.height - 290.0 * scale) / 2,
    );
    canvas.scale(scale, scale);

    _drawHaloAndSkyline(canvas);
    _drawGroundShadow(canvas);
    _drawRearPostsAndBunting(canvas);
    _drawChaiwala(canvas);
    _drawPushcartBody(canvas);
    _drawKettleAndGlasses(canvas);
    _drawAwningAndMarigolds(canvas);
    _drawWheels(canvas);

    canvas.restore();
  }

  void _drawHaloAndSkyline(Canvas canvas) {
    final center = const Offset(180, 148);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 320, height: 266),
      Paint()..color = const Color(0xFFFFEFC8),
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 300, height: 248),
      Paint()
        ..color = const Color(0xFFF6D99A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Subtle city skyline silhouettes behind the cart.
    final skylinePaint = Paint()..color = const Color(0xFFF6DFB1);
    final buildings = <Rect>[
      const Rect.fromLTWH(46, 130, 32, 62),
      const Rect.fromLTWH(82, 118, 28, 74),
      const Rect.fromLTWH(116, 136, 26, 56),
      const Rect.fromLTWH(218, 128, 30, 64),
      const Rect.fromLTWH(252, 112, 34, 80),
      const Rect.fromLTWH(290, 138, 26, 54),
    ];
    for (final rect in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        skylinePaint,
      );
    }

    // Subtle ambient glints.
    final glintPaint = Paint()..color = const Color(0xFFE7BA64);
    for (final pos in const [
      Offset(54, 154),
      Offset(308, 146),
      Offset(316, 180),
    ]) {
      canvas.drawCircle(pos, 2.2, glintPaint);
    }
  }

  void _drawGroundShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(180, 264), width: 254, height: 26),
      Paint()..color = const Color(0xFFEBD2A1),
    );
  }

  void _drawRearPostsAndBunting(Canvas canvas) {
    final postPaint = Paint()..color = _woodDark;
    final stroke = _stroke(2.4);

    for (final x in const [58.0, 290.0]) {
      final post = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 66, 9, 108),
        const Radius.circular(2),
      );
      canvas.drawRRect(post, postPaint);
      canvas.drawRRect(post, stroke);
    }

    // Bunting string + triangles.
    final stringPath = Path()
      ..moveTo(67, 74)
      ..quadraticBezierTo(180, 92, 290, 74);
    canvas.drawPath(stringPath, _stroke(1.6));

    final flagColors = <Color>[
      _teal,
      AppColors.saffron,
      _terracotta,
      AppColors.coinGold,
    ];
    const flagXs = [86.0, 110.0, 134.0, 224.0, 248.0, 270.0];
    for (var i = 0; i < flagXs.length; i++) {
      final x = flagXs[i];
      final topY = 76.0 + (i < 3 ? i * 2.0 : (5 - i) * 2.0);
      final flag = Path()
        ..moveTo(x - 7, topY)
        ..lineTo(x + 7, topY + 1)
        ..lineTo(x, topY + 12)
        ..close();
      canvas.drawPath(flag, Paint()..color = flagColors[i % flagColors.length]);
      canvas.drawPath(flag, _stroke(1.5));
    }
  }

  void _drawChaiwala(Canvas canvas) {
    final stroke = _stroke(2.4);

    // Torso / teal shirt + cream apron.
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(122, 134, 58, 42),
      const Radius.circular(18),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF7CB8AE));
    canvas.drawRRect(body, stroke);

    final apron = RRect.fromRectAndRadius(
      const Rect.fromLTWH(134, 146, 34, 30),
      const Radius.circular(8),
    );
    canvas.drawRRect(apron, Paint()..color = const Color(0xFFF7E9CC));
    canvas.drawRRect(apron, _stroke(2.0));

    // Raised right arm holding cutting chai glass.
    final arm = Path()
      ..moveTo(128, 152)
      ..quadraticBezierTo(108, 158, 102, 142)
      ..lineTo(111, 138)
      ..quadraticBezierTo(116, 148, 128, 144)
      ..close();
    canvas.drawPath(arm, Paint()..color = const Color(0xFFC58450));
    canvas.drawPath(arm, stroke);

    // Held chai glass.
    final heldGlass = Path()
      ..moveTo(94, 128)
      ..lineTo(110, 128)
      ..lineTo(108, 143)
      ..lineTo(96, 143)
      ..close();
    canvas.drawPath(heldGlass, Paint()..color = const Color(0xFFC47A40));
    canvas.drawPath(heldGlass, _stroke(2.0));
    canvas.drawLine(
      const Offset(95, 131),
      const Offset(109, 131),
      Paint()
        ..color = AppColors.cream
        ..strokeWidth = 2.0,
    );

    // Head & ears.
    for (final earX in const [130.0, 172.0]) {
      canvas.drawCircle(
        Offset(earX, 112),
        6,
        Paint()..color = const Color(0xFFC58450),
      );
      canvas.drawCircle(Offset(earX, 112), 6, stroke);
    }

    canvas.drawOval(
      const Rect.fromLTWH(131, 88, 40, 42),
      Paint()..color = const Color(0xFFCD8B55),
    );
    canvas.drawOval(const Rect.fromLTWH(131, 88, 40, 42), stroke);

    // Hair.
    final hair = Path()
      ..moveTo(130, 105)
      ..cubicTo(126, 86, 142, 76, 154, 78)
      ..cubicTo(168, 76, 178, 88, 171, 105)
      ..cubicTo(166, 95, 158, 93, 151, 95)
      ..cubicTo(143, 92, 135, 95, 130, 105)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF3A2116));
    canvas.drawPath(hair, stroke);

    // Eyes & eyebrows.
    final eyePaint = Paint()..color = _outline;
    canvas.drawCircle(const Offset(143, 107), 2.3, eyePaint);
    canvas.drawCircle(const Offset(159, 107), 2.3, eyePaint);
    canvas.drawLine(
      const Offset(138, 101),
      const Offset(147, 100),
      _stroke(2.0),
    );
    canvas.drawLine(
      const Offset(155, 100),
      const Offset(164, 101),
      _stroke(2.0),
    );

    // Mustache & warm smile.
    final mustache = Path()
      ..moveTo(151, 114)
      ..cubicTo(145, 111, 138, 116, 135, 119)
      ..cubicTo(140, 121, 147, 120, 151, 117)
      ..cubicTo(155, 120, 162, 121, 167, 119)
      ..cubicTo(164, 116, 157, 111, 151, 114)
      ..close();
    canvas.drawPath(mustache, Paint()..color = const Color(0xFF3A2116));

    final smile = Path()
      ..moveTo(145, 122)
      ..quadraticBezierTo(151, 127, 157, 122);
    canvas.drawPath(smile, _stroke(2.0));
  }

  void _drawPushcartBody(Canvas canvas) {
    final stroke = _stroke(2.6);

    // Push handle on the right.
    final handle = Path()
      ..moveTo(298, 184)
      ..lineTo(324, 173)
      ..cubicTo(328, 172, 330, 177, 326, 179)
      ..lineTo(298, 192)
      ..close();
    canvas.drawPath(handle, Paint()..color = _woodLight);
    canvas.drawPath(handle, stroke);

    // Side right panel (3D perspective).
    final rightSide = Path()
      ..moveTo(266, 176)
      ..lineTo(304, 168)
      ..lineTo(294, 232)
      ..lineTo(262, 244)
      ..close();
    canvas.drawPath(rightSide, Paint()..color = _woodDark);
    canvas.drawPath(rightSide, stroke);

    // Main front cart panel.
    final frontBody = Path()
      ..moveTo(56, 176)
      ..lineTo(266, 176)
      ..lineTo(262, 244)
      ..lineTo(62, 244)
      ..close();
    canvas.drawPath(frontBody, Paint()..color = _woodMid);
    canvas.drawPath(frontBody, stroke);

    // Horizontal wood plank accent lines.
    final plankPaint = Paint()
      ..color = const Color(0xFF8C4E26)
      ..strokeWidth = 1.6;
    canvas.drawLine(const Offset(60, 196), const Offset(264, 196), plankPaint);
    canvas.drawLine(const Offset(62, 226), const Offset(262, 226), plankPaint);

    // Front teal inset plaque with steaming cup emblem.
    final plaque = RRect.fromRectAndRadius(
      const Rect.fromLTWH(128, 198, 110, 32),
      const Radius.circular(6),
    );
    canvas.drawRRect(plaque, Paint()..color = _teal);
    canvas.drawRRect(
      plaque,
      Paint()
        ..color = const Color(0xFFF3D59B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Cup emblem on plaque.
    final cup = Path()
      ..moveTo(173, 209)
      ..lineTo(191, 209)
      ..cubicTo(191, 219, 187, 222, 182, 222)
      ..cubicTo(177, 222, 173, 219, 173, 209)
      ..close();
    canvas.drawPath(cup, Paint()..color = AppColors.cream);
    canvas.drawLine(
      const Offset(170, 224),
      const Offset(194, 224),
      Paint()
        ..color = AppColors.cream
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    // Steam dots on plaque.
    for (final dx in const [179.0, 185.0]) {
      canvas.drawLine(
        Offset(dx, 204),
        Offset(dx + 1, 207),
        Paint()
          ..color = AppColors.cream
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Countertop plank.
    final counter = Path()
      ..moveTo(46, 170)
      ..lineTo(74, 162)
      ..lineTo(312, 164)
      ..lineTo(312, 171)
      ..lineTo(266, 178)
      ..lineTo(46, 176)
      ..close();
    canvas.drawPath(counter, Paint()..color = const Color(0xFFD99254));
    canvas.drawPath(counter, stroke);
  }

  void _drawKettleAndGlasses(Canvas canvas) {
    final stroke = _stroke(2.2);

    // Steam curls above kettle.
    final steamPaint = Paint()
      ..color = const Color(0xFFFFFAEB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(214, 114)
        ..cubicTo(208, 106, 220, 102, 214, 94),
      steamPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(226, 112)
        ..cubicTo(221, 105, 232, 101, 227, 94),
      steamPaint,
    );

    // Kettle spout.
    final spout = Path()
      ..moveTo(199, 150)
      ..lineTo(186, 138)
      ..lineTo(192, 136)
      ..lineTo(203, 143)
      ..close();
    canvas.drawPath(spout, Paint()..color = _kettleShade);
    canvas.drawPath(spout, stroke);

    // Kettle handle.
    final handle = Path()
      ..moveTo(203, 136)
      ..cubicTo(203, 114, 235, 114, 235, 136);
    canvas.drawPath(
      handle,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      handle,
      Paint()
        ..color = _woodDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Kettle body.
    final kettleBody = Path()
      ..moveTo(200, 148)
      ..cubicTo(200, 134, 210, 130, 220, 130)
      ..cubicTo(230, 130, 240, 134, 240, 148)
      ..cubicTo(242, 160, 234, 168, 220, 168)
      ..cubicTo(206, 168, 198, 160, 200, 148)
      ..close();
    canvas.drawPath(kettleBody, Paint()..color = _kettleBlue);
    canvas.drawPath(kettleBody, stroke);

    // Kettle lid knob.
    canvas.drawOval(
      const Rect.fromLTWH(211, 125, 18, 7),
      Paint()..color = _kettleShade,
    );
    canvas.drawOval(const Rect.fromLTWH(211, 125, 18, 7), stroke);

    // 3 cutting chai glasses on the right counter.
    for (final gx in const [248.0, 263.0, 278.0]) {
      final glass = Path()
        ..moveTo(gx, 152)
        ..lineTo(gx + 11, 152)
        ..lineTo(gx + 9.5, 167)
        ..lineTo(gx + 1.5, 167)
        ..close();
      canvas.drawPath(glass, Paint()..color = const Color(0xFFB56E39));
      canvas.drawPath(glass, _stroke(1.8));
      canvas.drawLine(
        Offset(gx + 1, 155),
        Offset(gx + 10, 155),
        Paint()
          ..color = AppColors.cream
          ..strokeWidth = 1.6,
      );
    }
  }

  void _drawAwningAndMarigolds(Canvas canvas) {
    final stroke = _stroke(2.5);

    // Awning base trapezoid.
    final awningRect = Path()
      ..moveTo(46, 62)
      ..lineTo(74, 30)
      ..lineTo(290, 30)
      ..lineTo(316, 62)
      ..close();
    canvas.drawPath(awningRect, Paint()..color = AppColors.saffron);

    // Alternating terracotta stripes.
    const stripeCount = 9;
    for (var i = 0; i < stripeCount; i++) {
      if (i.isOdd) {
        final topLeft = 74.0 + (216.0 / stripeCount) * i;
        final topRight = 74.0 + (216.0 / stripeCount) * (i + 1);
        final botLeft = 46.0 + (270.0 / stripeCount) * i;
        final botRight = 46.0 + (270.0 / stripeCount) * (i + 1);
        final stripe = Path()
          ..moveTo(botLeft, 62)
          ..lineTo(topLeft, 30)
          ..lineTo(topRight, 30)
          ..lineTo(botRight, 62)
          ..close();
        canvas.drawPath(stripe, Paint()..color = _terracotta);
      }
    }
    canvas.drawPath(awningRect, stroke);

    // Scalloped valance.
    const scallops = 9;
    final segW = 270.0 / scallops;
    for (var i = 0; i < scallops; i++) {
      final left = 46.0 + segW * i;
      final scallop = Path()
        ..moveTo(left, 62)
        ..lineTo(left + segW, 62)
        ..arcToPoint(
          Offset(left, 62),
          radius: Radius.circular(segW / 2),
        )
        ..close();
      canvas.drawPath(
        scallop,
        Paint()..color = i.isEven ? AppColors.saffron : _terracotta,
      );
      canvas.drawPath(scallop, _stroke(2.0));
    }

    // Marigold garland hanging on left post.
    for (var i = 0; i < 4; i++) {
      final cy = 77.0 + i * 7.5;
      canvas.drawCircle(
        Offset(62.5, cy),
        4.2,
        Paint()..color = AppColors.saffron,
      );
      canvas.drawCircle(Offset(62.5, cy), 4.2, _stroke(1.4));
    }
  }

  void _drawWheels(Canvas canvas) {
    final stroke = _stroke(2.5);

    // Large spoked wooden wheel on the left.
    const bigCenter = Offset(94, 240);
    const bigRadius = 29.0;
    canvas.drawCircle(bigCenter, bigRadius, Paint()..color = _woodDark);
    canvas.drawCircle(bigCenter, bigRadius, stroke);
    canvas.drawCircle(
      bigCenter,
      21,
      Paint()..color = const Color(0xFFD99A5B),
    );
    canvas.drawCircle(bigCenter, 21, stroke);

    // 8 spokes.
    final spokePaint = Paint()
      ..color = const Color(0xFF7B4320)
      ..strokeWidth = 3.0;
    for (var i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i;
      canvas.drawLine(
        bigCenter,
        Offset(
          bigCenter.dx + math.cos(angle) * 20,
          bigCenter.dy + math.sin(angle) * 20,
        ),
        spokePaint,
      );
    }
    canvas.drawCircle(bigCenter, 6, Paint()..color = AppColors.saffron);
    canvas.drawCircle(bigCenter, 6, stroke);

    // Small caster wheel on the right.
    const smallCenter = Offset(276, 252);
    canvas.drawCircle(smallCenter, 11.5, Paint()..color = const Color(0xFF5C3824));
    canvas.drawCircle(smallCenter, 11.5, stroke);
    canvas.drawCircle(smallCenter, 5, Paint()..color = const Color(0xFFD99A5B));
    canvas.drawCircle(smallCenter, 5, _stroke(1.8));
  }

  Paint _stroke(double width) => Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Chai Cart Illustration', group: 'Stall')
Widget chaiCartIllustrationPreview() => const ChaiCartIllustration();
