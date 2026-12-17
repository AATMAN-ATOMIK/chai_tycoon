import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_chunky_button.dart';
import 'chai_gold_coin_icon.dart';
import 'chai_preview.dart';

/// 2-column grid achievement card for the Awards screen supporting
/// claimable, claimed, and locked-with-progress states.
class ChaiAchievementCard extends StatelessWidget {
  const ChaiAchievementCard({
    required this.title,
    required this.description,
    required this.medalIcon,
    required this.medalColor,
    required this.medalBorderColor,
    this.isLocked = false,
    this.isClaimed = false,
    this.rewardText,
    this.progress = 0.0,
    this.progressText,
    this.onClaim,
    super.key,
  });

  final String title;
  final String description;
  final IconData medalIcon;
  final Color medalColor;
  final Color medalBorderColor;
  final bool isLocked;
  final bool isClaimed;
  final String? rewardText;
  final double progress;
  final String? progressText;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      decoration: BoxDecoration(
        color: isLocked ? const Color(0xFFEDE4D4) : AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLocked ? AppColors.disabledBorder : AppColors.warmBorder,
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isLocked ? const Color(0xFFE0D7C7) : medalColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: isLocked ? const Color(0xFFB5AA9A) : medalBorderColor,
                width: 1.8,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              isLocked ? Icons.lock_rounded : medalIcon,
              size: 24,
              color: isLocked ? const Color(0xFF7D7164) : AppColors.deepBrown,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isLocked ? AppColors.disabledText : AppColors.deepBrown,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 10.5,
              color: isLocked ? const Color(0xFF837668) : AppColors.chaiBrown,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          if (isLocked) ...[
            if (progressText != null)
              Text(
                progressText!,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.disabledText,
                ),
              ),
            const SizedBox(height: 5),
            Container(
              height: 10,
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: const Color(0xFFDFD6C6),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: const Color(0xFFC2B7A6)),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFB39D84),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ] else if (isClaimed)
            const ChaiChunkyButton(
              tone: ChaiButtonTone.maxedGreen,
              height: 30,
              borderRadius: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: AppColors.positiveGreen,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Claimed',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.positiveGreen,
                    ),
                  ),
                ],
              ),
            )
          else
            ChaiChunkyButton(
              onPressed: onClaim,
              height: 30,
              borderRadius: 10,
              shadowDepth: 2,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Claim',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepBrown,
                      ),
                    ),
                    if (rewardText != null) ...[
                      const SizedBox(width: 6),
                      const ChaiGoldCoinIcon(size: 13),
                      const SizedBox(width: 3),
                      Text(
                        rewardText!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepBrown,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Achievement Cards (Claimable & Locked)', group: 'Cards')
Widget chaiAchievementCardPreview() => SizedBox(
  width: 340,
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: ChaiAchievementCard(
          title: 'First Cup',
          description: 'Brew your first chai',
          medalIcon: Icons.local_cafe_rounded,
          medalColor: AppColors.warmTile,
          medalBorderColor: AppColors.floatingRewardBorder,
          rewardText: '+100',
          onClaim: () {},
        ),
      ),
      const SizedBox(width: 12),
      const Expanded(
        child: ChaiAchievementCard(
          title: 'Tap Master',
          description: 'Tap the stall 1,000 times',
          medalIcon: Icons.touch_app_rounded,
          medalColor: AppColors.disabledBg,
          medalBorderColor: AppColors.disabledBorder,
          isLocked: true,
          progress: 0.64,
          progressText: '640 / 1000 taps',
        ),
      ),
    ],
  ),
);
