import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../upgrades/domain/upgrade_calculator.dart';
import '../../upgrades/domain/upgrade_catalog.dart';
import '../../upgrades/domain/upgrade_definition.dart';
import '../domain/game_engine.dart';
import '../domain/offline_calculator.dart';
import 'game_controller.dart';

/// Holds startup offline earnings if the player was away > 60 seconds.
final initialOfflineEarningsProvider = Provider<OfflineEarningsResult?>(
  (ref) => null,
);

final pendingOfflineEarningsProvider =
    NotifierProvider<PendingOfflineEarningsNotifier, OfflineEarningsResult?>(
      PendingOfflineEarningsNotifier.new,
    );

final class PendingOfflineEarningsNotifier
    extends Notifier<OfflineEarningsResult?> {
  @override
  OfflineEarningsResult? build() => ref.read(initialOfflineEarningsProvider);

  void dismiss() {
    state = null;
  }
}

/// Rebuilds listeners only when spendable [GameState.coins] changes.
final coinsProvider = Provider<double>(
  (ref) => ref.watch(gameControllerProvider.select((s) => s.coins)),
);

/// 1-second pulse used only when a timed boost is active so countdown UIs stay fresh.
final _boostHeartbeatProvider = StreamProvider<int>((ref) {
  final expiresAt = ref.watch(
    gameControllerProvider.select((s) => s.boostExpiresAt),
  );
  if (expiresAt == null) return const Stream<int>.empty();
  return Stream<int>.periodic(const Duration(seconds: 1), (tick) => tick);
});

/// Remaining ad-boost duration derived from absolute `boostExpiresAt` and [Clock].
final boostRemainingProvider = Provider<Duration>((ref) {
  final expiresAt = ref.watch(
    gameControllerProvider.select((s) => s.boostExpiresAt),
  );
  if (expiresAt == null) return Duration.zero;
  ref.watch(_boostHeartbeatProvider);
  final now = ref.watch(clockProvider).now();
  final diff = expiresAt.difference(now);
  return diff.isNegative ? Duration.zero : diff;
});

/// 1-second pulse used only while Instant Cash is on cooldown.
final _instantCashHeartbeatProvider = StreamProvider<int>((ref) {
  final availableAt = ref.watch(
    gameControllerProvider.select((s) => s.instantCashAvailableAt),
  );
  if (availableAt == null) return const Stream<int>.empty();
  return Stream<int>.periodic(const Duration(seconds: 1), (tick) => tick);
});

/// Remaining Instant Cash cooldown derived from `instantCashAvailableAt` and [Clock].
final instantCashCooldownRemainingProvider = Provider<Duration>((ref) {
  final availableAt = ref.watch(
    gameControllerProvider.select((s) => s.instantCashAvailableAt),
  );
  if (availableAt == null) return Duration.zero;
  ref.watch(_instantCashHeartbeatProvider);
  final now = ref.watch(clockProvider).now();
  final diff = availableAt.difference(now);
  return diff.isNegative ? Duration.zero : diff;
});

/// Instant Cash payout based on permanent CPS (excluding temporary ad boost).
final instantCashAmountProvider = Provider<double>((ref) {
  ref.watch(
    gameControllerProvider.select(
      (s) => (
        s.upgradeLevels,
        s.unspentFranchisePoints,
        s.spentFranchisePoints,
        s.franchisePerkLevels,
        s.isPro,
      ),
    ),
  );
  return GameEngine.calculateInstantCashAmount(
    ref.read(gameControllerProvider),
  );
});

/// Effective CPS rebuilt only when rate-determining state or boost active status changes.
final cpsProvider = Provider<double>((ref) {
  final rateKey = ref.watch(
    gameControllerProvider.select(
      (s) => (
        s.upgradeLevels,
        s.unspentFranchisePoints,
        s.spentFranchisePoints,
        s.franchisePerkLevels,
        s.isPro,
        s.boostExpiresAt,
      ),
    ),
  );
  final boostActive = ref.watch(
    boostRemainingProvider.select((remaining) => remaining > Duration.zero),
  );
  final now = ref.watch(clockProvider).now();
  final state = ref.read(gameControllerProvider);

  // Use boostActive to ensure recomputation the exact second a boost expires.
  final effectiveNow = boostActive ? now : now;
  assert(rateKey.$5 == state.isPro);
  return GameEngine.calculateEffectiveCps(state, effectiveNow);
});

/// Whether a single level of [upgradeId] can currently be afforded.
final canAffordProvider = Provider.family<bool, String>((ref, upgradeId) {
  return ref.watch(
    canAffordBulkProvider((upgradeId: upgradeId, mode: BuyMode.x1)),
  );
});

/// Whether [mode] levels of [upgradeId] can currently be afforded.
final canAffordBulkProvider =
    Provider.family<bool, ({String upgradeId, BuyMode mode})>((ref, args) {
      final def = UpgradeCatalog.byId(args.upgradeId);
      if (def == null) return false;

      final slice = ref.watch(
        gameControllerProvider.select(
          (s) => (coins: s.coins, level: s.upgradeLevel(args.upgradeId)),
        ),
      );
      final quote = UpgradeCalculator.quotePurchase(
        def,
        slice.level,
        slice.coins,
        args.mode,
      );
      return quote.canPurchase;
    });
