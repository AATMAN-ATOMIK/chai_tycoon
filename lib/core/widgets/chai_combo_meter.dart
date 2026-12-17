import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Ten-segment tap combo streak meter (`COMBO` + flame + segments + `6/10`).
class ChaiComboMeter extends StatelessWidget {
  const ChaiComboMeter({
    required this.combo,
    this.maxCombo = 10,
    super.key,
  });

  final int combo;
  final int maxCombo;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final clamped = combo.clamp(0, maxCombo);

    return Row(
      children: [
        const SizedBox(
          width: 15,
          height: 15,
          child: CustomPaint(painter: _ComboFlamePainter()),
        ),
        const SizedBox(width: 4),
        Text(
          'COMBO',
          style: textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: const Color(0xFF80553B),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < maxCombo; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    height: 8,
                    decoration: BoxDecoration(
                      color: i < clamped
                          ? AppColors.green
                          : AppColors.comboEmpty,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (i < maxCombo - 1) const SizedBox(width: 3),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$clamped/$maxCombo',
          style: textTheme.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: clamped > 0
                ? const Color(0xFF356B38)
                : AppColors.chaiBrown,
          ),
        ),
      ],
    );
  }
}

class _ComboFlamePainter extends CustomPainter {
  const _ComboFlamePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 38.0;
    canvas.save();
    canvas.scale(scale, scale);

    final outer = Path()
      ..moveTo(19.594, 2.969)
      ..cubicTo(21.969, 10.688, 14.844, 12.469, 17.219, 18.407)
      ..cubicTo(19.594, 17.813, 21.969, 15.438, 22.563, 12.469)
      ..cubicTo(29.094, 17.219, 32.063, 23.750, 29.688, 28.500)
      ..cubicTo(27.313, 33.250, 23.156, 35.625, 17.813, 35.625)
      ..cubicTo(9.500, 35.625, 4.750, 30.282, 5.938, 23.750)
      ..cubicTo(7.125, 17.219, 13.063, 12.469, 19.594, 2.969)
      ..close();

    canvas.drawPath(outer, Paint()..color = const Color(0xFFFFBA48));
    canvas.drawPath(
      outer,
      Paint()
        ..color = const Color(0xFF9D5421)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );

    final inner = Path()
      ..moveTo(17.812, 22.563)
      ..cubicTo(20.187, 26.719, 23.750, 26.719, 22.562, 30.282)
      ..cubicTo(21.375, 34.438, 13.656, 34.438, 13.656, 29.688)
      ..cubicTo(13.656, 26.719, 16.031, 25.532, 17.812, 22.563)
      ..close();

    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFF0B0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Combo Meter (6/10)', group: 'Indicators')
Widget chaiComboMeterPreview() => const SizedBox(
      width: 320,
      child: ChaiComboMeter(combo: 6),
    );
