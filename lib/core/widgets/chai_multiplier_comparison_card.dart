import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Displays `Current bonus` -> `After franchise` multiplier pills and the
/// golden Franchise Points earned banner inside the Franchise info card.
class ChaiMultiplierComparisonCard extends StatelessWidget {
  const ChaiMultiplierComparisonCard({
    required this.currentMultiplierText,
    required this.afterMultiplierText,
    required this.fpEarnedText,
    super.key,
  });

  final String currentMultiplierText;
  final String afterMultiplierText;
  final String fpEarnedText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _MultiplierPill(
                label: 'Current bonus',
                value: currentMultiplierText,
                backgroundColor: AppColors.tan,
                borderColor: AppColors.softBorder,
                labelColor: AppColors.chaiBrown,
                valueColor: AppColors.deepBrown,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: AppColors.saffronBorder,
              ),
            ),
            Expanded(
              child: _MultiplierPill(
                label: 'After franchise',
                value: afterMultiplierText,
                backgroundColor: AppColors.softGreenBg,
                borderColor: AppColors.softGreenBorder,
                labelColor: AppColors.positiveGreen,
                valueColor: AppColors.positiveGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.floatingRewardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.floatingRewardBorder,
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: AppColors.coinGold,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 11,
                  color: AppColors.deepBrown,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    text: 'Franchise Points you will earn: ',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.deepBrown,
                    ),
                    children: [
                      TextSpan(
                        text: fpEarnedText,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepBrown,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MultiplierPill extends StatelessWidget {
  const _MultiplierPill({
    required this.label,
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
    required this.labelColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color backgroundColor;
  final Color borderColor;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: valueColor,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Multiplier Comparison & FP Pill', group: 'Cards')
Widget chaiMultiplierComparisonCardPreview() => const SizedBox(
  width: 320,
  child: ChaiMultiplierComparisonCard(
    currentMultiplierText: 'x1.5',
    afterMultiplierText: 'x2.3',
    fpEarnedText: '+18',
  ),
);
