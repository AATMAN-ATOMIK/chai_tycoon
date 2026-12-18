import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_achievement_card.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../../core/widgets/chai_screen_header.dart';
import '../../game/domain/game_engine.dart';
import '../../game/domain/game_state.dart';
import '../../game/presentation/game_controller.dart';
import '../domain/achievement_catalog.dart';
import '../domain/achievement_definition.dart';

/// Awards (achievements) screen matching Paper's `Chai Empire · Awards` layout.
class AwardsScreen extends ConsumerWidget {
  const AwardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slice = ref.watch(
      gameControllerProvider.select(
        (s) => (
          claimedIds: s.claimedAchievementIds,
          totalTaps: s.totalTaps,
          totalCoinsEarnedAllTime: s.totalCoinsEarnedAllTime,
          totalUpgradesBought: s.totalUpgradesBought,
          franchiseCount: s.franchiseCount,
          highestStallIndex: s.highestStallIndex,
        ),
      ),
    );
    final achievements = AchievementCatalog.all;

    var unlockedCount = 0;
    for (final def in achievements) {
      final claimed = slice.claimedIds.contains(def.id);
      final progress = GameEngine.achievementProgressFromValues(
        achievement: def,
        totalTaps: slice.totalTaps,
        totalCoinsEarnedAllTime: slice.totalCoinsEarnedAllTime,
        totalUpgradesBought: slice.totalUpgradesBought,
        franchiseCount: slice.franchiseCount,
        highestStallIndex: slice.highestStallIndex,
      );
      if (claimed || progress >= def.target) {
        unlockedCount++;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChaiScreenHeader(
            title: 'Awards',
            trailing: _UnlockedCounterPill(
              unlockedCount: unlockedCount,
              totalCount: achievements.length,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 196,
              ),
              itemCount: achievements.length,
              itemBuilder: (context, index) {
                final def = achievements[index];
                final isClaimed = slice.claimedIds.contains(def.id);
                final current = GameEngine.achievementProgressFromValues(
                  achievement: def,
                  totalTaps: slice.totalTaps,
                  totalCoinsEarnedAllTime: slice.totalCoinsEarnedAllTime,
                  totalUpgradesBought: slice.totalUpgradesBought,
                  franchiseCount: slice.franchiseCount,
                  highestStallIndex: slice.highestStallIndex,
                );
                final isUnlocked = isClaimed || current >= def.target;
                final style = _medalStyleFor(def);

                return ChaiAchievementCard(
                  title: def.title,
                  description: def.description,
                  medalIcon: style.icon,
                  medalColor: style.fill,
                  medalBorderColor: style.border,
                  isLocked: !isUnlocked,
                  isClaimed: isClaimed,
                  rewardText: '+${NumberFormatter.format(def.rewardCoins)}',
                  progress: (current / def.target).clamp(0.0, 1.0),
                  progressText:
                      '${NumberFormatter.format(current)} / ${NumberFormatter.format(def.target)}',
                  onClaim: () => ref
                      .read(gameControllerProvider.notifier)
                      .claimAchievement(def.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static _MedalStyle _medalStyleFor(AchievementDefinition def) {
    return switch (def.id) {
      'first_pour' => const _MedalStyle(
        icon: Icons.local_cafe_rounded,
        fill: AppColors.warmTile,
        border: AppColors.floatingRewardBorder,
      ),
      'tap_master' => const _MedalStyle(
        icon: Icons.touch_app_rounded,
        fill: AppColors.peachTile,
        border: AppColors.saffron,
      ),
      'tap_legend' => const _MedalStyle(
        icon: Icons.bolt_rounded,
        fill: AppColors.purpleLight,
        border: AppColors.purple,
      ),
      'first_thousand' || 'hundred_k' || 'first_million' => const _MedalStyle(
        icon: Icons.monetization_on_rounded,
        fill: AppColors.floatingRewardBg,
        border: AppColors.floatingRewardBorder,
      ),
      'first_billion' => const _MedalStyle(
        icon: Icons.public_rounded,
        fill: Color(0xFFDCEEF5),
        border: Color(0xFF349B94),
      ),
      'gear_up' => const _MedalStyle(
        icon: Icons.build_rounded,
        fill: Color(0xFFDFF0E3),
        border: AppColors.green,
      ),
      'first_franchise' => const _MedalStyle(
        icon: Icons.workspace_premium_rounded,
        fill: AppColors.purpleLight,
        border: AppColors.purple,
      ),
      _ => const _MedalStyle(
        icon: Icons.emoji_events_rounded,
        fill: AppColors.warmTile,
        border: AppColors.floatingRewardBorder,
      ),
    };
  }
}

final class _MedalStyle {
  const _MedalStyle({
    required this.icon,
    required this.fill,
    required this.border,
  });

  final IconData icon;
  final Color fill;
  final Color border;
}

class _UnlockedCounterPill extends StatelessWidget {
  const _UnlockedCounterPill({
    required this.unlockedCount,
    required this.totalCount,
  });

  final int unlockedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warmBorder, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 18,
            color: AppColors.saffron,
          ),
          const SizedBox(width: 6),
          Text(
            '$unlockedCount / $totalCount unlocked',
            style: textTheme.labelLarge?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.deepBrown,
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Awards Screen', group: 'Screens', size: Size(390, 760))
Widget awardsScreenPreview() => ProviderScope(
  overrides: [
    initialGameStateProvider.overrideWithValue(
      GameState.initial(now: DateTime.utc(2026)).copyWith(
        totalTaps: 640,
        totalCoinsEarnedAllTime: 1500000,
        franchiseCount: 1,
        claimedAchievementIds: const {'first_pour'},
      ),
    ),
  ],
  child: const Scaffold(backgroundColor: AppColors.cream, body: AwardsScreen()),
);
