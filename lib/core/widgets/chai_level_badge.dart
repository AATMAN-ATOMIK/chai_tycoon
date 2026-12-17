import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Compact rounded badge/tag pill used for levels (`Lv. 12`), offer chips
/// (`REWARDED BOOST`, `+12.2M coins`, `NO ADS`, `2X FOREVER`), and status pills.
class ChaiLevelBadge extends StatelessWidget {
  const ChaiLevelBadge({
    required this.label,
    this.leadingIcon,
    this.backgroundColor = AppColors.tan,
    this.borderColor,
    this.textColor = AppColors.warmBrown,
    this.fontSize = 11,
    this.letterSpacing = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    this.borderRadius = 6,
    super.key,
  });

  final String label;
  final IconData? leadingIcon;
  final Color backgroundColor;
  final Color? borderColor;
  final Color textColor;
  final double fontSize;
  final double letterSpacing;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: fontSize + 2, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: letterSpacing,
              color: textColor,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Badges & Tag Chips', group: 'Icons & Badges')
Widget chaiLevelBadgePreview() => const Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChaiLevelBadge(label: 'Lv. 12'),
        ChaiLevelBadge(
          label: 'REWARDED BOOST',
          backgroundColor: AppColors.purpleLight,
          textColor: AppColors.purpleText,
          fontSize: 9.5,
          letterSpacing: 0.6,
        ),
        ChaiLevelBadge(
          label: '+12.2M coins',
          backgroundColor: AppColors.softGreenBg,
          textColor: AppColors.positiveGreen,
          fontSize: 10,
        ),
        ChaiLevelBadge(
          label: '2X FOREVER',
          backgroundColor: AppColors.floatingRewardBg,
          borderColor: AppColors.floatingRewardBorder,
          textColor: AppColors.floatingRewardText,
          fontSize: 9.5,
          letterSpacing: 0.5,
        ),
        ChaiLevelBadge(
          label: 'Away for 5h 12m',
          leadingIcon: Icons.schedule_rounded,
          borderColor: AppColors.softBorder,
          borderRadius: 14,
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        ),
      ],
    );
