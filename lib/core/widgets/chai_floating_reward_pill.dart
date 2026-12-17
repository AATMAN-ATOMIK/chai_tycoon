import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Floating sparkle reward pill (`+25`) displayed around the chai stall on tap.
class ChaiFloatingRewardPill extends StatelessWidget {
  const ChaiFloatingRewardPill({
    required this.amountText,
    super.key,
  });

  final String amountText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.floatingRewardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.floatingRewardBorder,
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x248C5019),
            offset: Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome,
            size: 12,
            color: Color(0xFFE39A25),
          ),
          const SizedBox(width: 4),
          Text(
            amountText,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.floatingRewardText,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Floating Brew Reward Pill', group: 'Icons & Badges')
Widget chaiFloatingRewardPillPreview() => const ChaiFloatingRewardPill(
      amountText: '+25',
    );
