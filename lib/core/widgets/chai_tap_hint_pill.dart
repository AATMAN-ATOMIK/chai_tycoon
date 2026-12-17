import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Subtle hint pill shown beneath the chai stall illustration (`TAP THE STALL`).
class ChaiTapHintPill extends StatelessWidget {
  const ChaiTapHintPill({
    this.label = 'TAP THE STALL',
    super.key,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.tan,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.touch_app_outlined,
            size: 14,
            color: AppColors.chaiBrown,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.chaiBrown,
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Tap Hint Pill', group: 'Indicators')
Widget chaiTapHintPillPreview() => const ChaiTapHintPill();
