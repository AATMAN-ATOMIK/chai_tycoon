import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Active multiplier countdown badge shown in the top HUD (e.g. `2x 09:42`).
class ChaiBoostBadge extends StatelessWidget {
  const ChaiBoostBadge({
    required this.multiplierText,
    required this.countdownText,
    this.onTap,
    super.key,
  });

  final String multiplierText;
  final String countdownText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.purpleLight,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.purpleLightBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 16,
                height: 18,
                child: CustomPaint(painter: _LightningPainter()),
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    multiplierText,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.purpleText,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    countdownText,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.purpleText,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LightningPainter extends CustomPainter {
  const _LightningPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 29.0;
    final sy = size.height / 38.5;
    canvas.save();
    canvas.scale(sx, sy);

    final path = Path()
      ..moveTo(15.813, 0)
      ..lineTo(0, 21.313)
      ..lineTo(11.688, 21.313)
      ..lineTo(9.625, 38.5)
      ..lineTo(28.875, 15.125)
      ..lineTo(16.5, 15.125)
      ..lineTo(19.938, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFA482DF));
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.purpleText
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Active 2x Boost Badge', group: 'HUD & Headers')
Widget chaiBoostBadgePreview() => const ChaiBoostBadge(
      multiplierText: '2x',
      countdownText: '09:42',
    );
