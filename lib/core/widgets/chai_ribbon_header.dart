import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Golden folded ribbon banner used at the top of the Welcome Back modal.
class ChaiRibbonHeader extends StatelessWidget {
  const ChaiRibbonHeader({
    required this.title,
    super.key,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Left and right ribbon tails.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size(26, 28),
                painter: const _RibbonTailPainter(isLeft: true),
              ),
              const SizedBox(width: 196),
              CustomPaint(
                size: const Size(26, 28),
                painter: const _RibbonTailPainter(isLeft: false),
              ),
            ],
          ),
          // Center golden banner pill.
          Container(
            width: 224,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFD859), AppColors.saffron],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.deepBrown, width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.saffronShadow,
                  offset: Offset(0, 2.5),
                  blurRadius: 0,
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: Color(0xFFFFF6CC),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepBrown,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: Color(0xFFFFF6CC),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RibbonTailPainter extends CustomPainter {
  const _RibbonTailPainter({required this.isLeft});

  final bool isLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (isLeft) {
      path
        ..moveTo(size.width, 4)
        ..lineTo(0, 4)
        ..lineTo(8, size.height * 0.5)
        ..lineTo(0, size.height - 2)
        ..lineTo(size.width, size.height - 2)
        ..close();
    } else {
      path
        ..moveTo(0, 4)
        ..lineTo(size.width, 4)
        ..lineTo(size.width - 8, size.height * 0.5)
        ..lineTo(size.width, size.height - 2)
        ..lineTo(0, size.height - 2)
        ..close();
    }

    canvas.drawPath(path, Paint()..color = const Color(0xFFE39321));
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.deepBrown
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

@ChaiPreview(name: 'Welcome Back Ribbon Header', group: 'Modals & Sheets')
Widget chaiRibbonHeaderPreview() => const ChaiRibbonHeader(
      title: 'Welcome Back!',
    );
