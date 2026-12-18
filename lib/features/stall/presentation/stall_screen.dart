import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_boost_badge.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_city_progress_banner.dart';
import '../../../core/widgets/chai_coin_balance_pill.dart';
import '../../../core/widgets/chai_combo_meter.dart';
import '../../../core/widgets/chai_floating_reward_pill.dart';
import '../../../core/widgets/chai_icon_button.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../../core/widgets/chai_rewarded_ad_banner.dart';
import '../../../core/widgets/chai_tap_hint_pill.dart';
import '../../boosts/presentation/boosts_sheet.dart';
import '../../game/domain/game_engine.dart';
import '../../game/presentation/combo_provider.dart';
import '../../game/presentation/game_controller.dart';
import '../../game/presentation/game_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../shell/presentation/main_shell_screen.dart';
import '../domain/stall_location.dart';
import 'widgets/chai_cart_illustration.dart';
import 'widgets/steaming_chai_cup_icon.dart';

/// Main game screen matching Paper's `Chai Empire · Main game` layout.
class StallScreen extends ConsumerStatefulWidget {
  const StallScreen({super.key});

  @override
  ConsumerState<StallScreen> createState() => _StallScreenState();
}

class _StallScreenState extends ConsumerState<StallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnimation;

  final List<_FloatingTapReward> _floatingRewards = <_FloatingTapReward>[];
  int _nextRewardId = 0;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _scaleAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.96), weight: 40),
          TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.02), weight: 35),
          TweenSequenceItem(tween: Tween(begin: 1.02, end: 1.0), weight: 25),
        ]).animate(
          CurvedAnimation(parent: _bounceController, curve: Curves.easeOut),
        );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap({bool fromStall = false}) {
    final prevState = ref.read(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final prevCombo = ref.read(comboProvider);
    final now = ref.read(clockProvider).now();
    final nextCombo = (prevCombo + 1).clamp(0, 10);
    final expectedReward = GameEngine.calculateTapCoins(
      prevState,
      now,
      combo: nextCombo,
      baseTapCoins: controller.cachedBaseTapCoins,
      permanentMultiplier: controller.cachedPermanentMultiplier,
    );

    controller.tap();
    unawaited(_bounceController.forward(from: 0));
    _spawnFloatingReward(expectedReward, alternateSide: fromStall);
  }

  void _spawnFloatingReward(double amount, {required bool alternateSide}) {
    final id = _nextRewardId++;
    final sideLeft = id.isEven;
    final entry = _FloatingTapReward(
      id: id,
      text: '+${NumberFormatter.format(amount)}',
      isLeft: alternateSide ? sideLeft : !sideLeft,
      verticalShift: (id % 3) * 10.0,
    );

    setState(() {
      _floatingRewards.add(entry);
      if (_floatingRewards.length > 6) {
        _floatingRewards.removeAt(0);
      }
    });

    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _floatingRewards.removeWhere((item) => item.id == id);
      });
    });
  }

  Future<void> _openBoosts() async {
    final scope = MainShellScope.maybeOf(context);
    if (scope != null) {
      await scope.onOpenBoosts(context);
    } else {
      await showBoostsSheet(context);
    }
  }

  Future<void> _openSettings() async {
    final scope = MainShellScope.maybeOf(context);
    if (scope != null) {
      await scope.onOpenSettings(context);
    } else {
      await showSettingsDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeight = constraints.maxHeight < 580;

        final content = Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StallTopBar(
                onOpenBoosts: _openBoosts,
                onOpenSettings: _openSettings,
              ),
              SizedBox(height: isCompactHeight ? 8 : 12),
              const _GameTitleHeader(),
              SizedBox(height: isCompactHeight ? 6 : 8),
              if (isCompactHeight)
                _StallTapSection(
                  scaleAnimation: _scaleAnimation,
                  floatingRewards: _floatingRewards,
                  onTapStall: () => _handleTap(fromStall: true),
                  illustrationHeight: 175,
                )
              else
                Expanded(
                  child: _StallTapSection(
                    scaleAnimation: _scaleAnimation,
                    floatingRewards: _floatingRewards,
                    onTapStall: () => _handleTap(fromStall: true),
                  ),
                ),
              SizedBox(height: isCompactHeight ? 8 : 10),
              ChaiChunkyButton(
                onPressed: () => _handleTap(),
                height: 50,
                borderRadius: 16,
                shadowDepth: 3.5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SteamingChaiCupIcon(size: 30),
                    const SizedBox(width: 10),
                    Text(
                      'TAP TO BREW',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: AppColors.deepBrown,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: _ComboMeterSection(),
              ),
              const SizedBox(height: 10),
              const _CityProgressSection(),
              const SizedBox(height: 10),
              ChaiRewardedAdBanner(
                title: 'Watch Ad: 2x Earnings for 10 min',
                onPressed: _openBoosts,
              ),
            ],
          ),
        );

        if (isCompactHeight) {
          return SingleChildScrollView(child: content);
        }
        return content;
      },
    );
  }
}

class _StallTopBar extends ConsumerWidget {
  const _StallTopBar({
    required this.onOpenBoosts,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenBoosts;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinDisplayProvider);
    final cps = ref.watch(cpsProvider);
    final remaining = ref.watch(boostRemainingProvider);
    final boostActive = remaining > Duration.zero;

    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: coins),
                duration: cps > 0
                    ? const Duration(milliseconds: 95)
                    : Duration.zero,
                curve: Curves.linear,
                builder: (context, animatedCoins, _) {
                  return ChaiCoinBalancePill(
                    balanceText: NumberFormatter.format(animatedCoins),
                    rateText: '+${NumberFormatter.format(cps)} / sec',
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ChaiBoostBadge(
          multiplierText: '2x',
          countdownText: boostActive
              ? DurationFormatter.formatCountdown(remaining)
              : 'Boost',
          onTap: onOpenBoosts,
        ),
        const SizedBox(width: 8),
        ChaiIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Settings',
          onPressed: onOpenSettings,
        ),
      ],
    );
  }
}

class _GameTitleHeader extends StatelessWidget {
  const _GameTitleHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'THE STREET CHAI TYCOON',
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: AppColors.mutedBrown,
          ),
        ),
        Text(
          'Chai Empire',
          textAlign: TextAlign.center,
          style: textTheme.displayLarge?.copyWith(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: AppColors.deepBrown,
            height: 1.05,
          ),
        ),
      ],
    );
  }
}

class _StallTapSection extends StatelessWidget {
  const _StallTapSection({
    required this.scaleAnimation,
    required this.floatingRewards,
    required this.onTapStall,
    this.illustrationHeight,
  });

  final Animation<double> scaleAnimation;
  final List<_FloatingTapReward> floatingRewards;
  final VoidCallback onTapStall;
  final double? illustrationHeight;

  @override
  Widget build(BuildContext context) {
    final cartWidget = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapStall,
      child: ScaleTransition(
        scale: scaleAnimation,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            const ChaiCartIllustration(width: 310, height: 245),
            for (final item in floatingRewards)
              Positioned(
                key: ValueKey<int>(item.id),
                left: item.isLeft ? 8 : null,
                right: item.isLeft ? null : 10,
                top: item.isLeft ? null : (54 - item.verticalShift),
                bottom: item.isLeft ? (48 + item.verticalShift) : null,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOut,
                  builder: (context, t, child) {
                    return Transform.translate(
                      offset: Offset(0, -24 * t),
                      child: Opacity(
                        opacity: (1.0 - t).clamp(0.0, 1.0),
                        child: child,
                      ),
                    );
                  },
                  child: ChaiFloatingRewardPill(amountText: item.text),
                ),
              ),
          ],
        ),
      ),
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: illustrationHeight != null
          ? MainAxisSize.min
          : MainAxisSize.max,
      children: [
        if (illustrationHeight != null)
          SizedBox(
            height: illustrationHeight,
            child: FittedBox(fit: BoxFit.contain, child: cartWidget),
          )
        else
          Flexible(
            child: FittedBox(fit: BoxFit.contain, child: cartWidget),
          ),
        const SizedBox(height: 4),
        const ChaiTapHintPill(label: 'TAP THE STALL'),
      ],
    );
  }
}

class _ComboMeterSection extends ConsumerWidget {
  const _ComboMeterSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final combo = ref.watch(comboProvider);
    return ChaiComboMeter(combo: combo);
  }
}

class _CityProgressSection extends ConsumerWidget {
  const _CityProgressSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slice = ref.watch(
      gameControllerProvider.select(
        (s) => (
          stallIndex: s.highestStallIndex,
          step: _computeSubStep(s.highestStallIndex, s.totalCoinsEarnedAllTime),
        ),
      ),
    );

    final safeIndex = slice.stallIndex.clamp(0, StallLocations.all.length - 1);
    final location = StallLocations.all[safeIndex];
    final currentStep = slice.step;

    return ChaiCityProgressBanner(
      label: '${location.city} - Stall $currentStep/5',
      currentStep: currentStep,
    );
  }

  static int _computeSubStep(int stallIndex, double totalCoinsAllTime) {
    if (stallIndex >= StallLocations.all.length - 1) {
      return 5;
    }
    final currentThreshold = StallLocations.all[stallIndex].unlockCoinsAllTime;
    final nextThreshold = StallLocations.all[stallIndex + 1].unlockCoinsAllTime;
    final span = nextThreshold - currentThreshold;
    if (span <= 0) return 5;
    final ratio = ((totalCoinsAllTime - currentThreshold) / span).clamp(
      0.0,
      1.0,
    );
    return 1 + (ratio * 4).floor().clamp(0, 4);
  }
}

final class _FloatingTapReward {
  const _FloatingTapReward({
    required this.id,
    required this.text,
    required this.isLeft,
    required this.verticalShift,
  });

  final int id;
  final String text;
  final bool isLeft;
  final double verticalShift;
}

@ChaiPreview(
  name: 'Stall Screen (Main Game)',
  group: 'Screens',
  size: Size(390, 760),
)
Widget stallScreenPreview() => ProviderScope(
  child: const Scaffold(backgroundColor: AppColors.cream, body: StallScreen()),
);
