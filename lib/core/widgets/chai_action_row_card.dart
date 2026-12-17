import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_chunky_button.dart';
import 'chai_gold_coin_icon.dart';
import 'chai_icon_tile.dart';
import 'chai_level_badge.dart';
import 'chai_preview.dart';

/// Versatile horizontal action card used for Upgrades, Franchise Perks, and
/// Boosts & Shop offers. Supports optional highlighted border and top badge.
class ChaiActionRowCard extends StatelessWidget {
  const ChaiActionRowCard({
    required this.leading,
    required this.title,
    required this.trailing,
    this.levelLabel,
    this.effectText,
    this.subtitle,
    this.chips = const <Widget>[],
    this.highlighted = false,
    this.topBadgeLabel,
    super.key,
  });

  final Widget leading;
  final String title;
  final Widget trailing;
  final String? levelLabel;
  final String? effectText;
  final String? subtitle;
  final List<Widget> chips;
  final bool highlighted;
  final String? topBadgeLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFFFF3CC) : AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted
              ? AppColors.floatingRewardBorder
              : AppColors.warmBorder,
          width: highlighted ? 1.8 : 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBrown,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.chaiBrown,
                      height: 1.25,
                    ),
                  ),
                ],
                if (levelLabel != null || effectText != null) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (levelLabel != null) ChaiLevelBadge(label: levelLabel!),
                      if (effectText != null)
                        Text(
                          effectText!,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.positiveGreen,
                          ),
                        ),
                    ],
                  ),
                ],
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: chips,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );

    if (topBadgeLabel == null) {
      return card;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: card,
        ),
        Positioned(
          top: 0,
          left: 14,
          child: ChaiLevelBadge(
            label: topBadgeLabel!,
            leadingIcon: Icons.star_rounded,
            backgroundColor: AppColors.coinGold,
            borderColor: AppColors.saffronBorder,
            textColor: AppColors.deepBrown,
            fontSize: 9.5,
            letterSpacing: 0.5,
            borderRadius: 10,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
        ),
      ],
    );
  }
}

@ChaiPreview(name: 'Action Row Cards (Upgrade & Pro)', group: 'Cards')
Widget chaiActionRowCardPreview() {
  return SizedBox(
    width: 340,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChaiActionRowCard(
          leading: const ChaiIconTile(
            backgroundColor: AppColors.peachTile,
            child: Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.deepBrown,
              size: 30,
            ),
          ),
          title: 'Better Stove',
          levelLabel: 'Lv. 12',
          effectText: '+5 coins/sec',
          trailing: ChaiChunkyButton(
            onPressed: () {},
            width: 82,
            height: 44,
            borderRadius: 11,
            shadowDepth: 2.5,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'BUY',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBrown,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ChaiGoldCoinIcon(size: 13),
                    SizedBox(width: 3),
                    Text(
                      '1.2K',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepBrown,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ChaiActionRowCard(
          highlighted: true,
          topBadgeLabel: 'BEST VALUE',
          leading: const ChaiIconTile(
            backgroundColor: AppColors.peachTile,
            child: Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.deepBrown,
              size: 30,
            ),
          ),
          title: 'Chai Empire Pro',
          subtitle: 'Remove ads + permanent 2x earnings',
          chips: const [
            ChaiLevelBadge(
              label: 'NO ADS',
              backgroundColor: AppColors.softGreenBg,
              borderColor: AppColors.softGreenBorder,
              textColor: AppColors.positiveGreen,
              fontSize: 9,
            ),
            ChaiLevelBadge(
              label: '2X FOREVER',
              backgroundColor: AppColors.floatingRewardBg,
              borderColor: AppColors.floatingRewardBorder,
              textColor: AppColors.floatingRewardText,
              fontSize: 9,
            ),
          ],
          trailing: ChaiChunkyButton(
            onPressed: () {},
            width: 86,
            height: 46,
            borderRadius: 12,
            shadowDepth: 2.5,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'BUY PRO',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBrown,
                  ),
                ),
                Text(
                  '\$2.99',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
