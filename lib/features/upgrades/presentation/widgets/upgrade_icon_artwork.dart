import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/chai_icon_tile.dart';
import '../../../../core/widgets/chai_preview.dart';
import '../../domain/upgrade_catalog.dart';

/// Tinted icon tile with custom vector-styled artwork for each upgrade ID.
class UpgradeIconArtwork extends StatelessWidget {
  const UpgradeIconArtwork({
    required this.upgradeId,
    this.size = 56,
    super.key,
  });

  final String upgradeId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final config = _resolveConfig(upgradeId);

    return ChaiIconTile(
      size: size,
      borderRadius: 13,
      backgroundColor: config.tileColor,
      child: CustomPaint(
        size: Size.square(size * 0.72),
        painter: _UpgradeArtworkPainter(upgradeId),
      ),
    );
  }

  _UpgradeTileConfig _resolveConfig(String id) {
    return switch (id) {
      UpgradeCatalog.betterStoveId =>
        const _UpgradeTileConfig(AppColors.peachTile),
      UpgradeCatalog.chaiMasalaId =>
        const _UpgradeTileConfig(AppColors.peachTile),
      UpgradeCatalog.helperRameshId =>
        const _UpgradeTileConfig(Color(0xFFDFF0E3)),
      UpgradeCatalog.deliveryBoyId =>
        const _UpgradeTileConfig(Color(0xFFDCEEF5)),
      UpgradeCatalog.secondCartId =>
        const _UpgradeTileConfig(AppColors.tanTile),
      UpgradeCatalog.neonSignId =>
        const _UpgradeTileConfig(Color(0xFFECE2FA)),
      _ => const _UpgradeTileConfig(AppColors.warmTile),
    };
  }
}

final class _UpgradeTileConfig {
  const _UpgradeTileConfig(this.tileColor);

  final Color tileColor;
}

class _UpgradeArtworkPainter extends CustomPainter {
  const _UpgradeArtworkPainter(this.upgradeId);

  final String upgradeId;
  static const Color _ink = Color(0xFF462E29);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 48.0;
    canvas.save();
    canvas.scale(s, s);

    switch (upgradeId) {
      case UpgradeCatalog.betterStoveId:
        _drawStove(canvas);
      case UpgradeCatalog.chaiMasalaId:
        _drawMasalaJar(canvas);
      case UpgradeCatalog.helperRameshId:
        _drawHelper(canvas);
      case UpgradeCatalog.deliveryBoyId:
        _drawScooter(canvas);
      case UpgradeCatalog.secondCartId:
        _drawMiniCart(canvas);
      case UpgradeCatalog.neonSignId:
        _drawNeonSign(canvas);
      default:
        _drawStove(canvas);
    }

    canvas.restore();
  }

  void _drawStove(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Teal stove box.
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6, 22, 36, 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF349B94));
    canvas.drawRRect(body, stroke);

    // Top surface.
    final top = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8, 19, 32, 8),
      const Radius.circular(3),
    );
    canvas.drawRRect(top, Paint()..color = const Color(0xFF77CFC0));
    canvas.drawRRect(top, stroke);

    // Burner ring.
    canvas.drawOval(
      const Rect.fromLTWH(15, 20, 18, 6),
      Paint()..color = const Color(0xFF5C4237),
    );
    canvas.drawOval(const Rect.fromLTWH(15, 20, 18, 6), _stroke(1.6));

    // Flame.
    final flame = Path()
      ..moveTo(24, 6)
      ..cubicTo(30, 11, 31, 18, 24, 21)
      ..cubicTo(17, 18, 18, 11, 24, 6)
      ..close();
    canvas.drawPath(flame, Paint()..color = const Color(0xFFFF893D));
    canvas.drawPath(flame, stroke);
    canvas.drawCircle(
      const Offset(24, 16),
      3,
      Paint()..color = const Color(0xFFFFCF62),
    );

    // Knob.
    canvas.drawCircle(
      const Offset(14, 31),
      3,
      Paint()..color = const Color(0xFFAA7754),
    );
    canvas.drawCircle(const Offset(14, 31), 3, _stroke(1.5));
  }

  void _drawMasalaJar(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Glass jar body.
    final jar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10, 13, 22, 26),
      const Radius.circular(5),
    );
    canvas.drawRRect(jar, Paint()..color = const Color(0xFFFFF5DE));
    canvas.drawRRect(jar, stroke);

    // Spice fill inside.
    final spice = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 22, 18, 15),
      const Radius.circular(3),
    );
    canvas.drawRRect(spice, Paint()..color = const Color(0xFFC1783B));

    // Lid.
    final lid = RRect.fromRectAndRadius(
      const Rect.fromLTWH(12, 7, 18, 6),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(lid, Paint()..color = const Color(0xFFE0A458));
    canvas.drawRRect(lid, stroke);

    // Cinnamon sticks in front.
    final stick1 = RRect.fromRectAndRadius(
      const Rect.fromLTWH(28, 25, 6, 15),
      const Radius.circular(2),
    );
    canvas.save();
    canvas.translate(31, 32);
    canvas.rotate(0.4);
    canvas.translate(-31, -32);
    canvas.drawRRect(stick1, Paint()..color = const Color(0xFF9C5427));
    canvas.drawRRect(stick1, _stroke(1.6));
    canvas.restore();

    // Star anise dot.
    canvas.drawCircle(
      const Offset(35, 37),
      4,
      Paint()..color = const Color(0xFF7B3E1E),
    );
    canvas.drawCircle(const Offset(35, 37), 4, _stroke(1.5));
  }

  void _drawHelper(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Shirt & apron.
    final shirt = RRect.fromRectAndRadius(
      const Rect.fromLTWH(11, 29, 26, 13),
      const Radius.circular(6),
    );
    canvas.drawRRect(shirt, Paint()..color = const Color(0xFF4CA59C));
    canvas.drawRRect(shirt, stroke);

    final apron = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 33, 16, 9),
      const Radius.circular(3),
    );
    canvas.drawRRect(apron, Paint()..color = const Color(0xFFFFF4DC));
    canvas.drawRRect(apron, _stroke(1.6));

    // Head.
    canvas.drawOval(
      const Rect.fromLTWH(13, 10, 22, 21),
      Paint()..color = const Color(0xFFCC8B57),
    );
    canvas.drawOval(const Rect.fromLTWH(13, 10, 22, 21), stroke);

    // Hair & headband.
    final hair = Path()
      ..moveTo(13, 19)
      ..cubicTo(12, 9, 20, 6, 24, 6)
      ..cubicTo(28, 6, 36, 9, 35, 19)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF3E261B));
    canvas.drawPath(hair, stroke);

    final band = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13, 13, 22, 4.5),
      const Radius.circular(2),
    );
    canvas.drawRRect(band, Paint()..color = AppColors.saffron);
    canvas.drawRRect(band, _stroke(1.5));

    // Eyes & smile.
    canvas.drawCircle(const Offset(20, 22), 1.5, Paint()..color = _ink);
    canvas.drawCircle(const Offset(28, 22), 1.5, Paint()..color = _ink);
    canvas.drawArc(
      const Rect.fromLTWH(20, 23, 8, 5),
      0.2,
      2.7,
      false,
      _stroke(1.6),
    );
  }

  void _drawScooter(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Wheels.
    for (final cx in const [13.0, 35.0]) {
      canvas.drawCircle(
        Offset(cx, 36),
        5.5,
        Paint()..color = const Color(0xFF56443B),
      );
      canvas.drawCircle(Offset(cx, 36), 5.5, stroke);
      canvas.drawCircle(
        Offset(cx, 36),
        2.2,
        Paint()..color = AppColors.tan,
      );
    }

    // Delivery box on back.
    final box = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 13, 14, 12),
      const Radius.circular(3),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xFF3E9C94));
    canvas.drawRRect(box, stroke);

    // Scooter body.
    final frame = Path()
      ..moveTo(9, 28)
      ..lineTo(22, 28)
      ..lineTo(30, 17)
      ..lineTo(35, 17)
      ..lineTo(37, 34)
      ..lineTo(27, 34)
      ..lineTo(21, 34)
      ..lineTo(9, 34)
      ..close();
    canvas.drawPath(frame, Paint()..color = AppColors.coinGold);
    canvas.drawPath(frame, stroke);

    // Handlebar.
    canvas.drawLine(const Offset(28, 13), const Offset(35, 13), _stroke(2.2));
  }

  void _drawMiniCart(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Posts.
    canvas.drawLine(const Offset(11, 18), const Offset(11, 30), _stroke(2.2));
    canvas.drawLine(const Offset(36, 18), const Offset(36, 30), _stroke(2.2));

    // Awning.
    final awning = Path()
      ..moveTo(7, 18)
      ..lineTo(13, 10)
      ..lineTo(35, 10)
      ..lineTo(41, 18)
      ..close();
    canvas.drawPath(awning, Paint()..color = const Color(0xFFDC694A));
    canvas.drawPath(awning, stroke);

    // Body.
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10, 26, 28, 11),
      const Radius.circular(2),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFFCA7150));
    canvas.drawRRect(body, stroke);

    // Wheel.
    canvas.drawCircle(
      const Offset(15, 37),
      5.5,
      Paint()..color = const Color(0xFFAD593C),
    );
    canvas.drawCircle(const Offset(15, 37), 5.5, stroke);
    canvas.drawCircle(
      const Offset(34, 38),
      3,
      Paint()..color = const Color(0xFF6B4230),
    );
    canvas.drawCircle(const Offset(34, 38), 3, _stroke(1.6));
  }

  void _drawNeonSign(Canvas canvas) {
    final stroke = _stroke(2.0);
    // Hanging wire.
    canvas.drawLine(const Offset(16, 12), const Offset(24, 6), _stroke(1.8));
    canvas.drawLine(const Offset(32, 12), const Offset(24, 6), _stroke(1.8));

    // Dark sign board.
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 12, 34, 27),
      const Radius.circular(6),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFF2D203A));
    canvas.drawRRect(board, stroke);

    // Glowing pink inner frame.
    final inner = RRect.fromRectAndRadius(
      const Rect.fromLTWH(10, 15, 28, 21),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..color = const Color(0xFFE07BD6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Glowing cup silhouette.
    final cup = Path()
      ..moveTo(18, 23)
      ..lineTo(30, 23)
      ..cubicTo(30, 29, 27, 32, 24, 32)
      ..cubicTo(21, 32, 18, 29, 18, 23)
      ..close();
    canvas.drawPath(
      cup,
      Paint()
        ..color = const Color(0xFFFFA3EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(
      const Offset(16, 33.5),
      const Offset(32, 33.5),
      Paint()
        ..color = const Color(0xFFFFA3EB)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  Paint _stroke(double width) => Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant _UpgradeArtworkPainter oldDelegate) =>
      oldDelegate.upgradeId != upgradeId;
}

@ChaiPreview(name: 'Upgrade Icon Artworks', group: 'Upgrades')
Widget upgradeIconArtworkPreview() => const Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.betterStoveId),
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.chaiMasalaId),
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.helperRameshId),
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.deliveryBoyId),
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.secondCartId),
        UpgradeIconArtwork(upgradeId: UpgradeCatalog.neonSignId),
      ],
    );
