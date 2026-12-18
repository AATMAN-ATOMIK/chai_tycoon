import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_action_row_card.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_coin_balance_pill.dart';
import '../../../core/widgets/chai_icon_tile.dart';
import '../../../core/widgets/chai_level_badge.dart';
import '../../../core/widgets/chai_multiplier_comparison_card.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../../core/widgets/chai_progress_bar.dart';
import '../../../core/widgets/chai_screen_header.dart';
import '../../game/domain/game_state.dart';
import '../../game/presentation/game_controller.dart';
import '../domain/franchise_perk.dart';
import '../domain/prestige_formula.dart';
import 'widgets/franchise_hero_illustration.dart';

/// Franchise (prestige) screen matching Paper's `Chai Empire · Franchise` layout.
class FranchiseScreen extends ConsumerWidget {
  const FranchiseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slice = ref.watch(
      gameControllerProvider.select(
        (s) => (
          coins: s.coins,
          totalCoinsForPrestige: s.totalCoinsForPrestige,
          totalFranchisePoints: s.totalFranchisePoints,
          unspentFp: s.unspentFranchisePoints,
          highestStallIndex: s.highestStallIndex,
          perkLevels: s.franchisePerkLevels,
        ),
      ),
    );

    final earnableFp = PrestigeFormula.calculateEarnablePoints(
      slice.totalCoinsForPrestige,
      slice.totalFranchisePoints,
    );
    final currentMult = PrestigeFormula.permanentMultiplier(
      slice.totalFranchisePoints,
    );
    final afterMult = PrestigeFormula.permanentMultiplier(
      slice.totalFranchisePoints + earnableFp,
    );

    final nextTotalFp = slice.totalFranchisePoints + earnableFp + 1;
    final nextFpThreshold = PrestigeFormula.coinsRequiredForTotalPoints(
      nextTotalFp,
    );
    final nextFpProgress = (slice.totalCoinsForPrestige / nextFpThreshold)
        .clamp(0.0, 1.0);
    final canFranchise = earnableFp > 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChaiScreenHeader(
            title: 'Open a Franchise',
            trailing: ChaiCoinBalancePill(
              balanceText: NumberFormatter.format(slice.coins),
              compact: true,
            ),
          ),
          const SizedBox(height: 12),
          FranchiseHeroIllustration(highestStallIndex: slice.highestStallIndex),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.ivoryCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.warmBorder, width: 1.4),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Reset your progress for a permanent earnings multiplier.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.chaiBrown,
                  ),
                ),
                const SizedBox(height: 12),
                ChaiMultiplierComparisonCard(
                  currentMultiplierText: 'x${currentMult.toStringAsFixed(1)}',
                  afterMultiplierText: 'x${afterMult.toStringAsFixed(1)}',
                  fpEarnedText: '+$earnableFp',
                ),
                const SizedBox(height: 12),
                ChaiProgressBar(
                  progress: nextFpProgress,
                  leadingLabel:
                      'Reach ${NumberFormatter.format(nextFpThreshold)} coins for next franchise FP',
                  trailingLabel: '${(nextFpProgress * 100).round()}%',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ChaiChunkyButton(
            onPressed: canFranchise
                ? () => ref
                      .read(gameControllerProvider.notifier)
                      .performFranchise()
                : null,
            tone: canFranchise
                ? ChaiButtonTone.saffron
                : ChaiButtonTone.disabled,
            height: 48,
            borderRadius: 16,
            shadowDepth: 3.5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.workspace_premium_rounded,
                  size: 22,
                  color: canFranchise
                      ? AppColors.deepBrown
                      : AppColors.disabledText,
                ),
                const SizedBox(width: 8),
                Text(
                  'OPEN FRANCHISE',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: canFranchise
                        ? AppColors.deepBrown
                        : AppColors.disabledText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: AppColors.chaiBrown,
              ),
              SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Your coins and upgrades will reset.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.chaiBrown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'FRANCHISE PERKS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppColors.chaiBrown,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ChaiLevelBadge(
                label: '${slice.unspentFp} FP Available',
                leadingIcon: Icons.workspace_premium_rounded,
                backgroundColor: AppColors.floatingRewardBg,
                borderColor: AppColors.floatingRewardBorder,
                textColor: AppColors.deepBrown,
                fontSize: 10.5,
                borderRadius: 12,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < FranchisePerkCatalog.all.length; i++) ...[
            _FranchisePerkRow(
              perk: FranchisePerkCatalog.all[i],
              level: slice.perkLevels[FranchisePerkCatalog.all[i].id] ?? 0,
              unspentFp: slice.unspentFp,
            ),
            if (i < FranchisePerkCatalog.all.length - 1)
              const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _FranchisePerkRow extends ConsumerWidget {
  const _FranchisePerkRow({
    required this.perk,
    required this.level,
    required this.unspentFp,
  });

  final FranchisePerk perk;
  final int level;
  final int unspentFp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMaxed = perk.isMaxed(level);
    final cost = perk.costAtLevel(level);
    final canBuy = !isMaxed && cost > 0 && unspentFp >= cost;
    final isKettle = perk.id == FranchisePerkCatalog.goldenKettleId;

    return ChaiActionRowCard(
      leading: ChaiIconTile(
        size: 48,
        borderRadius: 12,
        backgroundColor: isKettle ? AppColors.warmTile : AppColors.purpleLight,
        child: Icon(
          isKettle ? Icons.local_cafe_rounded : Icons.bolt_rounded,
          size: 26,
          color: isKettle ? AppColors.saffronBorder : AppColors.purpleText,
        ),
      ),
      title: perk.name,
      levelLabel: 'Lv. $level',
      effectText: perk.description,
      trailing: isMaxed
          ? const ChaiChunkyButton(
              tone: ChaiButtonTone.maxedGreen,
              width: 80,
              height: 40,
              borderRadius: 11,
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'MAXED',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.positiveGreen,
                ),
              ),
            )
          : ChaiChunkyButton(
              onPressed: canBuy
                  ? () => ref
                        .read(gameControllerProvider.notifier)
                        .buyFranchisePerk(perk.id)
                  : null,
              tone: canBuy ? ChaiButtonTone.saffron : ChaiButtonTone.disabled,
              width: 80,
              height: 40,
              borderRadius: 11,
              shadowDepth: 2.5,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    level == 0 ? 'UNLOCK' : 'UPGRADE',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: canBuy
                          ? AppColors.deepBrown
                          : AppColors.disabledText,
                    ),
                  ),
                  Text(
                    '$cost FP',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: canBuy
                          ? AppColors.deepBrown
                          : AppColors.disabledText,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

@ChaiPreview(name: 'Franchise Screen', group: 'Screens', size: Size(390, 800))
Widget franchiseScreenPreview() => ProviderScope(
  overrides: [
    initialGameStateProvider.overrideWithValue(
      GameState.initial(now: DateTime.utc(2026)).copyWith(
        coins: 35000000,
        totalCoinsThisRun: 35000000,
        totalCoinsEarnedAllTime: 35000000,
        totalCoinsForPrestige: 35000000,
        unspentFranchisePoints: 12,
        spentFranchisePoints: 5,
        franchiseCount: 1,
        highestStallIndex: 1,
        franchisePerkLevels: const {
          FranchisePerkCatalog.goldenKettleId: 2,
          FranchisePerkCatalog.quickStartId: 1,
        },
      ),
    ),
  ],
  child: const Scaffold(
    backgroundColor: AppColors.cream,
    body: FranchiseScreen(),
  ),
);
