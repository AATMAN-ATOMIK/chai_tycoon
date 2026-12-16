import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../game/domain/offline_calculator.dart';
import '../../game/presentation/game_providers.dart';

/// Persistent 4-tab shell displaying the HUD header and bottom navigation bar.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({
    required this.navigationShell,
    required this.onOpenBoosts,
    required this.onOpenSettings,
    required this.onShowOfflineEarnings,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final Future<void> Function(BuildContext context) onOpenBoosts;
  final Future<void> Function(BuildContext context) onOpenSettings;
  final Future<void> Function(
    BuildContext context,
    OfflineEarningsResult result,
  ) onShowOfflineEarnings;

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  bool _checkedOfflineDialog = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedOfflineDialog) return;
    _checkedOfflineDialog = true;

    final pending = ref.read(pendingOfflineEarningsProvider);
    if (pending != null && pending.shouldShowDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(pendingOfflineEarningsProvider.notifier).dismiss();
        unawaited(widget.onShowOfflineEarnings(context, pending));
      });
    }
  }

  void _onSelectBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const _CoinHudReadout(),
        actions: [
          const _BoostIndicatorChip(),
          IconButton(
            tooltip: 'Boosts & Shop',
            icon: const Icon(Icons.bolt_rounded),
            onPressed: () => widget.onOpenBoosts(context),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => widget.onOpenSettings(context),
          ),
        ],
      ),
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: _onSelectBranch,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Stall',
          ),
          NavigationDestination(
            icon: Icon(Icons.upgrade_outlined),
            selectedIcon: Icon(Icons.upgrade_rounded),
            label: 'Upgrades',
          ),
          NavigationDestination(
            icon: Icon(Icons.public_outlined),
            selectedIcon: Icon(Icons.public_rounded),
            label: 'Franchise',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events_rounded),
            label: 'Awards',
          ),
        ],
      ),
    );
  }
}

/// Isolated coin & CPS HUD so 10 Hz ticks rebuild only this widget.
class _CoinHudReadout extends ConsumerWidget {
  const _CoinHudReadout();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    final cps = ref.watch(cpsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.monetization_on_rounded, color: AppColors.coinGold),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              NumberFormatter.format(coins),
              style: textTheme.titleLarge,
            ),
            Text(
              NumberFormatter.formatRate(cps),
              style: textTheme.labelSmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _BoostIndicatorChip extends ConsumerWidget {
  const _BoostIndicatorChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = ref.watch(boostRemainingProvider);
    if (remaining <= Duration.zero) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Chip(
        backgroundColor: AppColors.purple.withValues(alpha: 0.16),
        side: BorderSide.none,
        label: Text(
          '2x ${DurationFormatter.formatCountdown(remaining)}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.purple,
              ),
        ),
      ),
    );
  }
}
