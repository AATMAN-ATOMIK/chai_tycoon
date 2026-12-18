import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_action_row_card.dart';
import '../../../core/widgets/chai_bottom_sheet_shell.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_gold_coin_icon.dart';
import '../../../core/widgets/chai_icon_tile.dart';
import '../../../core/widgets/chai_level_badge.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../game/domain/game_state.dart';
import '../../game/presentation/game_controller.dart';
import '../../game/presentation/game_providers.dart';

/// Opens the Boosts & Shop bottom sheet via [showModalBottomSheet].
Future<void> showBoostsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x883B2212),
    builder: (_) => const BoostsSheet(),
  );
}

/// Boosts & Shop bottom sheet matching Paper's `Chai Empire · Boosts & Shop` layout.
class BoostsSheet extends ConsumerWidget {
  const BoostsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = ref.watch(boostRemainingProvider);
    final instantCashAmount = ref.watch(instantCashAmountProvider);
    final instantCashCooldown = ref.watch(instantCashCooldownRemainingProvider);
    final isPro = ref.watch(gameControllerProvider.select((s) => s.isPro));
    final boostActive = remaining > Duration.zero;
    final onInstantCashCooldown = instantCashCooldown > Duration.zero;

    return ChaiBottomSheetShell(
      title: 'BOOSTS & SHOP',
      subtitle: 'Power up your chai empire',
      onClose: () => Navigator.of(context).maybePop(),
      footer: TextButton(
        onPressed: () =>
            ref.read(gameControllerProvider.notifier).restorePurchases(),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.chaiBrown,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text(
          'Restore purchases',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.chaiBrown,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.chaiBrown,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChaiActionRowCard(
            leading: const ChaiIconTile(
              size: 50,
              borderRadius: 13,
              backgroundColor: AppColors.purpleLight,
              child: Icon(
                Icons.bolt_rounded,
                size: 28,
                color: AppColors.purpleText,
              ),
            ),
            title: '2x Earnings - 10 min',
            subtitle: 'Double all stall & tap coins',
            chips: [
              ChaiLevelBadge(
                label: boostActive
                    ? 'ACTIVE ${DurationFormatter.formatCountdown(remaining)}'
                    : 'REWARDED BOOST',
                backgroundColor: AppColors.purpleLight,
                textColor: AppColors.purpleText,
                fontSize: 9,
                letterSpacing: 0.5,
              ),
            ],
            trailing: _WatchAdPillButton(
              enabled: true,
              onPressed: () =>
                  ref.read(gameControllerProvider.notifier).activateAdBoost(),
            ),
          ),
          const SizedBox(height: 10),
          ChaiActionRowCard(
            leading: const ChaiIconTile(
              size: 50,
              borderRadius: 13,
              backgroundColor: AppColors.warmTile,
              child: ChaiGoldCoinIcon(size: 30),
            ),
            title: 'Instant Cash',
            subtitle: '1 hour of earnings',
            chips: [
              ChaiLevelBadge(
                label: onInstantCashCooldown
                    ? 'COOLDOWN ${DurationFormatter.formatCountdown(instantCashCooldown)}'
                    : '+${NumberFormatter.format(instantCashAmount)} coins',
                backgroundColor: onInstantCashCooldown
                    ? AppColors.warmTile
                    : AppColors.softGreenBg,
                textColor: onInstantCashCooldown
                    ? AppColors.chaiBrown
                    : AppColors.positiveGreen,
                fontSize: 9.5,
              ),
            ],
            trailing: _WatchAdPillButton(
              enabled: instantCashAmount > 0 && !onInstantCashCooldown,
              onPressed: () =>
                  ref.read(gameControllerProvider.notifier).claimInstantCash(),
            ),
          ),
          const SizedBox(height: 8),
          ChaiActionRowCard(
            highlighted: true,
            topBadgeLabel: 'BEST VALUE',
            leading: const ChaiIconTile(
              size: 50,
              borderRadius: 13,
              backgroundColor: AppColors.peachTile,
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 28,
                color: AppColors.deepBrown,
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
            trailing: isPro
                ? const ChaiChunkyButton(
                    tone: ChaiButtonTone.maxedGreen,
                    width: 92,
                    height: 44,
                    borderRadius: 12,
                    padding: EdgeInsets.symmetric(horizontal: 6),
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
                          'OWNED',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.positiveGreen,
                          ),
                        ),
                      ],
                    ),
                  )
                : ChaiChunkyButton(
                    onPressed: () =>
                        ref.read(gameControllerProvider.notifier).purchasePro(),
                    tone: ChaiButtonTone.saffron,
                    width: 92,
                    height: 44,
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
                            letterSpacing: 0.6,
                            color: AppColors.deepBrown,
                          ),
                        ),
                        Text(
                          '\$2.99',
                          style: TextStyle(
                            fontSize: 15,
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
}

class _WatchAdPillButton extends StatelessWidget {
  const _WatchAdPillButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ChaiChunkyButton(
      onPressed: enabled ? onPressed : null,
      tone: enabled ? ChaiButtonTone.purple : ChaiButtonTone.disabled,
      width: 92,
      height: 42,
      borderRadius: 12,
      shadowDepth: 2.5,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: enabled
                  ? AppColors.purpleBadgeBg
                  : AppColors.disabledBorder,
              borderRadius: BorderRadius.circular(5),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.play_arrow_rounded,
              size: 13,
              color: enabled ? AppColors.cream : AppColors.disabledText,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'Watch Ad',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: enabled ? AppColors.white : AppColors.disabledText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(
  name: 'Boosts & Shop Sheet',
  group: 'Screens',
  size: Size(390, 520),
)
Widget boostsSheetPreview() => ProviderScope(
  overrides: [
    initialGameStateProvider.overrideWithValue(
      GameState.initial(now: DateTime.utc(2026)).copyWith(
        upgradeLevels: const {'better_stove': 10, 'helper_ramesh': 600},
      ),
    ),
  ],
  child: const Align(alignment: Alignment.bottomCenter, child: BoostsSheet()),
);
