import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chai_preview.dart';

/// Dawn illustration of the sleeping chai stall and stretching chaiwala
/// shown inside the Welcome Back offline-earnings modal.
class SleepingStallIllustration extends StatelessWidget {
  const SleepingStallIllustration({
    this.height = 132,
    super.key,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF3E0BF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warmBorder, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: const _SleepingStallPainter(),
      ),
    );
  }
}

class _SleepingStallPainter extends CustomPainter {
  const _SleepingStallPainter();

  static const Color _ink = Color(0xFF4A2A15);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 300.0;
    final sy = size.height / 132.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Warm dawn radial glow & faint skyline.
    canvas.drawCircle(
      const Offset(140, 82),
      84,
      Paint()..color = const Color(0xFFFAF0D3),
    );
    final skyPaint = Paint()..color = const Color(0xFFE7D0A7);
    for (final rect in const [
      Rect.fromLTWH(16, 76, 26, 36),
      Rect.fromLTWH(48, 66, 22, 46),
      Rect.fromLTWH(232, 68, 28, 44),
      Rect.fromLTWH(264, 78, 22, 34),
    ]) {
      canvas.drawRect(rect, skyPaint);
    }

    // Ground shadows.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 114), width: 146, height: 14),
      Paint()..color = const Color(0xFFE3C89A),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(230, 114), width: 70, height: 12),
      Paint()..color = const Color(0xFFE3C89A),
    );

    // Dawn crescent moon.
    final moonOuter = Path()
      ..addOval(const Rect.fromLTWH(18, 12, 22, 22));
    final moonCut = Path()
      ..addOval(const Rect.fromLTWH(24, 10, 20, 20));
    final moon = Path.combine(PathOperation.difference, moonOuter, moonCut);
    canvas.drawPath(moon, Paint()..color = AppColors.coinGold);
    canvas.drawPath(moon, _stroke(1.4));

    // Floating Zzzs.
    _drawZ(canvas, const Offset(140, 32), 11);
    _drawZ(canvas, const Offset(152, 22), 13);
    _drawZ(canvas, const Offset(164, 12), 15);

    // Sleeping stall on the left.
    _drawSleepingCart(canvas);

    // Stretching chaiwala on the right.
    _drawStretchingChaiwala(canvas);

    canvas.restore();
  }

  void _drawZ(Canvas canvas, Offset origin, double size) {
    final p = Paint()
      ..color = AppColors.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(origin.dx + size * 0.7, origin.dy)
      ..lineTo(origin.dx, origin.dy + size * 0.75)
      ..lineTo(origin.dx + size * 0.7, origin.dy + size * 0.75);
    canvas.drawPath(path, p);
  }

  void _drawSleepingCart(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Posts.
    canvas.drawLine(const Offset(44, 52), const Offset(44, 84), _stroke(2.6));
    canvas.drawLine(const Offset(154, 52), const Offset(154, 84), _stroke(2.6));

    // Striped awning.
    final awning = Path()
      ..moveTo(32, 52)
      ..lineTo(44, 34)
      ..lineTo(154, 34)
      ..lineTo(166, 52)
      ..close();
    canvas.drawPath(awning, Paint()..color = AppColors.saffron);
    for (var i = 0; i < 6; i++) {
      if (i.isOdd) {
        final wTop = 110.0 / 6;
        final wBot = 134.0 / 6;
        final stripe = Path()
          ..moveTo(32 + wBot * i, 52)
          ..lineTo(44 + wTop * i, 34)
          ..lineTo(44 + wTop * (i + 1), 34)
          ..lineTo(32 + wBot * (i + 1), 52)
          ..close();
        canvas.drawPath(stripe, Paint()..color = const Color(0xFFD65E3D));
      }
    }
    canvas.drawPath(awning, stroke);

    // Sleeping "zz" hanging sign.
    final sign = RRect.fromRectAndRadius(
      const Rect.fromLTWH(49, 57, 22, 13),
      const Radius.circular(3),
    );
    canvas.drawRRect(sign, Paint()..color = AppColors.ivoryCard);
    canvas.drawRRect(sign, _stroke(1.5));

    // Resting blue kettle with sleepy face.
    final kettle = RRect.fromRectAndRadius(
      const Rect.fromLTWH(106, 65, 22, 18),
      const Radius.circular(8),
    );
    canvas.drawRRect(kettle, Paint()..color = const Color(0xFF91BCCB));
    canvas.drawRRect(kettle, _stroke(1.8));
    canvas.drawArc(
      const Rect.fromLTWH(111, 72, 4, 3),
      0,
      3.1,
      false,
      _stroke(1.4),
    );
    canvas.drawArc(
      const Rect.fromLTWH(119, 72, 4, 3),
      0,
      3.1,
      false,
      _stroke(1.4),
    );

    // Two glasses.
    for (final gx in const [82.0, 93.0]) {
      canvas.drawRect(
        Rect.fromLTWH(gx, 72, 7, 11),
        Paint()..color = const Color(0xFFD9B990),
      );
      canvas.drawRect(Rect.fromLTWH(gx, 72, 7, 11), _stroke(1.4));
    }

    // Pushcart body.
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(40, 83, 118, 22),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFB36835));
    canvas.drawRRect(body, stroke);

    // Front teal plaque.
    final plaque = RRect.fromRectAndRadius(
      const Rect.fromLTWH(76, 90, 48, 11),
      const Radius.circular(3),
    );
    canvas.drawRRect(plaque, Paint()..color = const Color(0xFF367A75));
    canvas.drawRRect(plaque, _stroke(1.3));

    // Wheels.
    canvas.drawCircle(
      const Offset(58, 107),
      11,
      Paint()..color = const Color(0xFF8B4C24),
    );
    canvas.drawCircle(const Offset(58, 107), 11, stroke);
    canvas.drawCircle(
      const Offset(58, 107),
      6,
      Paint()..color = const Color(0xFFD99A5B),
    );
    canvas.drawCircle(
      const Offset(146, 110),
      5,
      Paint()..color = const Color(0xFF6B4230),
    );
    canvas.drawCircle(const Offset(146, 110), 5, stroke);
  }

  void _drawStretchingChaiwala(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Legs / boots.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(218, 96, 9, 16),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF5A3928),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(233, 96, 9, 16),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF5A3928),
    );

    // Raised stretching arms.
    final leftArm = Path()
      ..moveTo(214, 68)
      ..quadraticBezierTo(196, 56, 200, 36)
      ..lineTo(208, 36)
      ..quadraticBezierTo(206, 52, 218, 60)
      ..close();
    canvas.drawPath(leftArm, Paint()..color = const Color(0xFFCC8B57));
    canvas.drawPath(leftArm, stroke);

    final rightArm = Path()
      ..moveTo(246, 68)
      ..quadraticBezierTo(264, 56, 260, 36)
      ..lineTo(252, 36)
      ..quadraticBezierTo(254, 52, 242, 60)
      ..close();
    canvas.drawPath(rightArm, Paint()..color = const Color(0xFFCC8B57));
    canvas.drawPath(rightArm, stroke);

    // Torso & apron.
    final torso = RRect.fromRectAndRadius(
      const Rect.fromLTWH(212, 60, 36, 38),
      const Radius.circular(10),
    );
    canvas.drawRRect(torso, Paint()..color = const Color(0xFF7CB8AE));
    canvas.drawRRect(torso, stroke);

    final apron = RRect.fromRectAndRadius(
      const Rect.fromLTWH(217, 68, 26, 30),
      const Radius.circular(4),
    );
    canvas.drawRRect(apron, Paint()..color = const Color(0xFFF7E9CC));
    canvas.drawRRect(apron, _stroke(1.6));

    // Head.
    canvas.drawOval(
      const Rect.fromLTWH(215, 28, 30, 31),
      Paint()..color = const Color(0xFFCC8B57),
    );
    canvas.drawOval(const Rect.fromLTWH(215, 28, 30, 31), stroke);

    // Hair.
    final hair = Path()
      ..moveTo(214, 41)
      ..cubicTo(212, 25, 224, 21, 230, 22)
      ..cubicTo(238, 21, 248, 27, 246, 41)
      ..cubicTo(240, 34, 220, 34, 214, 41)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF3A2116));
    canvas.drawPath(hair, stroke);

    // Eyes, mustache, yawning mouth.
    canvas.drawCircle(const Offset(224, 43), 1.6, Paint()..color = _ink);
    canvas.drawCircle(const Offset(236, 43), 1.6, Paint()..color = _ink);
    canvas.drawLine(const Offset(222, 48), const Offset(238, 48), _stroke(2.2));
    canvas.drawOval(
      const Rect.fromLTWH(226, 50, 8, 6),
      Paint()..color = const Color(0xFF9E4B3A),
    );
  }

  Paint _stroke(double width) => Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Sleeping Stall Illustration', group: 'Modals & Sheets')
Widget sleepingStallIllustrationPreview() => const SizedBox(
      width: 310,
      child: SleepingStallIllustration(),
    );
