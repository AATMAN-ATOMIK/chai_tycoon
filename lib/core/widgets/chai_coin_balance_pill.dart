import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_gold_coin_icon.dart';
import 'chai_preview.dart';

/// Displays the player's coin balance, either as the full HUD pill with CPS rate
/// or as a compact wallet pill for sub-screen headers.
class ChaiCoinBalancePill extends StatelessWidget {
  const ChaiCoinBalancePill({
    required this.balanceText,
    this.rateText,
    this.compact = false,
    super.key,
  });

  final String balanceText;
  final String? rateText;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (compact) {
      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.ivoryCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.warmBorder, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ChaiGoldCoinIcon(size: 20),
            const SizedBox(width: 6),
            Text(
              balanceText,
              style: textTheme.titleLarge?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.deepBrown,
                height: 1.1,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 58,
      padding: const EdgeInsets.only(left: 10, right: 16),
      decoration: BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warmBorder, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ChaiGoldCoinIcon(size: 34),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                balanceText,
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepBrown,
                  height: 1.05,
                ),
              ),
              if (rateText != null)
                Text(
                  rateText!,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.positiveGreen,
                    height: 1.15,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'HUD Coin Pill', group: 'HUD & Headers')
Widget chaiCoinBalancePillHudPreview() => const ChaiCoinBalancePill(
      balanceText: '12.4M',
      rateText: '+3.4K / sec',
    );

@ChaiPreview(name: 'Compact Coin Pill', group: 'HUD & Headers')
Widget chaiCoinBalancePillCompactPreview() => const ChaiCoinBalancePill(
      balanceText: '35.0M',
      compact: true,
    );
