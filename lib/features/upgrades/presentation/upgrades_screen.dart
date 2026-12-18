import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_action_row_card.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_coin_balance_pill.dart';
import '../../../core/widgets/chai_gold_coin_icon.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../../core/widgets/chai_screen_header.dart';
import '../../../core/widgets/chai_segmented_control.dart';
import '../../game/domain/game_state.dart';
import '../../game/presentation/game_controller.dart';
import '../../game/presentation/game_providers.dart';
import '../domain/upgrade_calculator.dart';
import '../domain/upgrade_catalog.dart';
import '../domain/upgrade_definition.dart';
import 'widgets/upgrade_icon_artwork.dart';

/// Category filter tabs displayed on the Upgrades screen.
enum UpgradeCategory { tapPower, helpers, stalls }

/// Upgrades shop screen matching Paper's `Chai Empire · Upgrades` layout.
class UpgradesScreen extends ConsumerStatefulWidget {
  const UpgradesScreen({super.key});

  @override
  ConsumerState<UpgradesScreen> createState() => _UpgradesScreenState();
}

class _UpgradesScreenState extends ConsumerState<UpgradesScreen> {
  UpgradeCategory _selectedCategory = UpgradeCategory.tapPower;
  BuyMode _buyMode = BuyMode.x1;

  List<UpgradeDefinition> get _visibleUpgrades {
    final ids = switch (_selectedCategory) {
      UpgradeCategory.tapPower => const {
        UpgradeCatalog.betterStoveId,
        UpgradeCatalog.chaiMasalaId,
        UpgradeCatalog.brassKettleId,
      },
      UpgradeCategory.helpers => const {
        UpgradeCatalog.helperRameshId,
        UpgradeCatalog.deliveryBoyId,
        UpgradeCatalog.railwayKioskId,
        UpgradeCatalog.collegeCanteenId,
        UpgradeCatalog.itParkBarId,
      },
      UpgradeCategory.stalls => const {
        UpgradeCatalog.secondCartId,
        UpgradeCatalog.neonSignId,
        UpgradeCatalog.franchiseBrandingId,
        UpgradeCatalog.heritageTeahouseId,
        UpgradeCatalog.highwayDhabaId,
        UpgradeCatalog.airportLoungeId,
        UpgradeCatalog.globalRoasteryId,
      },
    };
    return UpgradeCatalog.all
        .where((def) => ids.contains(def.id))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final upgrades = _visibleUpgrades;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _UpgradesHeader(),
          const SizedBox(height: 12),
          ChaiSegmentedControl<UpgradeCategory>(
            options: const [
              (value: UpgradeCategory.tapPower, label: 'Tap Power'),
              (value: UpgradeCategory.helpers, label: 'Helpers'),
              (value: UpgradeCategory.stalls, label: 'Stalls'),
            ],
            selected: _selectedCategory,
            onChanged: (next) => setState(() => _selectedCategory = next),
          ),
          const SizedBox(height: 12),
          _BuyQuantityBar(
            buyMode: _buyMode,
            onChanged: (next) => setState(() => _buyMode = next),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: upgrades.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _UpgradeShopRow(
                  definition: upgrades[index],
                  buyMode: _buyMode,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradesHeader extends ConsumerWidget {
  const _UpgradesHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinDisplayProvider);
    return ChaiScreenHeader(
      title: 'Upgrades',
      trailing: ChaiCoinBalancePill(
        balanceText: NumberFormatter.format(coins),
        compact: true,
      ),
    );
  }
}

class _BuyQuantityBar extends StatelessWidget {
  const _BuyQuantityBar({required this.buyMode, required this.onChanged});

  final BuyMode buyMode;
  final ValueChanged<BuyMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'UPGRADE SHOP',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.chaiBrown,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Buy',
              style: textTheme.labelLarge?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.chaiBrown,
              ),
            ),
            const SizedBox(width: 6),
            ChaiSegmentedControl<BuyMode>(
              style: ChaiSegmentedStyle.compactQuantity,
              options: const [
                (value: BuyMode.x1, label: 'x1'),
                (value: BuyMode.x10, label: 'x10'),
                (value: BuyMode.max, label: 'Max'),
              ],
              selected: buyMode,
              onChanged: onChanged,
            ),
          ],
        ),
      ],
    );
  }
}

class _UpgradeShopRow extends ConsumerWidget {
  const _UpgradeShopRow({required this.definition, required this.buyMode});

  final UpgradeDefinition definition;
  final BuyMode buyMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slice = ref.watch(
      gameControllerProvider.select(
        (s) => (coins: s.coins, level: s.upgradeLevel(definition.id)),
      ),
    );
    final quote = UpgradeCalculator.quotePurchase(
      definition,
      slice.level,
      slice.coins,
      buyMode,
    );

    return ChaiActionRowCard(
      leading: UpgradeIconArtwork(upgradeId: definition.id),
      title: definition.name,
      levelLabel: 'Lv. ${slice.level}',
      effectText: _formatEffect(definition),
      trailing: _UpgradeBuyButton(
        isMaxed: definition.isMaxed(slice.level),
        quote: quote,
        onPressed: () {
          ref
              .read(gameControllerProvider.notifier)
              .buyUpgrade(definition.id, mode: buyMode);
        },
      ),
    );
  }

  static String _formatEffect(UpgradeDefinition def) {
    return switch (def.effectType) {
      UpgradeEffectType.cps =>
        '+${NumberFormatter.format(def.effectPerLevel)} coins/sec',
      UpgradeEffectType.tap =>
        '+${NumberFormatter.format(def.effectPerLevel)} coins/tap',
      UpgradeEffectType.incomeMultiplier =>
        '+${(def.effectPerLevel * 100).round()}% stall income',
    };
  }
}

class _UpgradeBuyButton extends StatelessWidget {
  const _UpgradeBuyButton({
    required this.isMaxed,
    required this.quote,
    required this.onPressed,
  });

  final bool isMaxed;
  final UpgradePurchaseQuote quote;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (isMaxed) {
      return const ChaiChunkyButton(
        tone: ChaiButtonTone.maxedGreen,
        width: 86,
        height: 46,
        borderRadius: 12,
        padding: EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 13,
                  color: AppColors.positiveGreen,
                ),
                SizedBox(width: 3),
                Text(
                  'MAX',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.positiveGreen,
                  ),
                ),
              ],
            ),
            Text(
              'FULLY UPGRADED',
              style: TextStyle(
                fontSize: 7,
                fontWeight: FontWeight.w700,
                color: AppColors.positiveGreen,
              ),
            ),
          ],
        ),
      );
    }

    final affordable = quote.canPurchase;
    final topLabel = affordable
        ? (quote.count > 1 ? 'BUY x${quote.count}' : 'BUY')
        : 'NEED MORE';

    return ChaiChunkyButton(
      onPressed: affordable ? onPressed : null,
      tone: affordable ? ChaiButtonTone.saffron : ChaiButtonTone.disabled,
      width: 86,
      height: 46,
      borderRadius: 12,
      shadowDepth: 2.5,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            topLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: affordable ? AppColors.deepBrown : AppColors.disabledText,
            ),
          ),
          const SizedBox(height: 1),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChaiGoldCoinIcon(size: 13, opacity: affordable ? 1.0 : 0.58),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  NumberFormatter.format(quote.cost),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: affordable
                        ? AppColors.deepBrown
                        : AppColors.disabledText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Upgrades Screen', group: 'Screens', size: Size(390, 760))
Widget upgradesScreenPreview() => ProviderScope(
  overrides: [
    initialGameStateProvider.overrideWithValue(
      GameState.initial(now: DateTime.utc(2026)).copyWith(
        coins: 12400000,
        upgradeLevels: const {
          UpgradeCatalog.betterStoveId: 12,
          UpgradeCatalog.chaiMasalaId: 8,
          UpgradeCatalog.helperRameshId: 6,
          UpgradeCatalog.deliveryBoyId: 4,
          UpgradeCatalog.secondCartId: 3,
          UpgradeCatalog.neonSignId: 20,
        },
      ),
    ),
  ],
  child: const Scaffold(
    backgroundColor: AppColors.cream,
    body: UpgradesScreen(),
  ),
);
