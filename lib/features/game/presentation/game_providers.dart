import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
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

  void present(OfflineEarningsResult result) {
    state = result;
  }

  void dismiss() {
    state = null;
  }
}

/// Rebuilds listeners only when spendable [GameState.coins] changes.
final coinsProvider = Provider<double>(
  (ref) => ref.watch(gameControllerProvider.select((s) => s.coins)),
);

/// Throttled coin balance for HUD display, updating at most ~10 Hz (every 100ms).
final coinDisplayProvider = NotifierProvider<CoinDisplayNotifier, double>(
  CoinDisplayNotifier.new,
);

final class CoinDisplayNotifier extends Notifier<double> {
  static const Duration _throttleWindow = AppConstants.tickDuration;

  Timer? _windowTimer;
  double? _pendingCoins;
  DateTime? _lastEmitClock;

  @override
  double build() {
    _windowTimer?.cancel();
    _windowTimer = null;
    _pendingCoins = null;
    _lastEmitClock = null;

    ref.onDispose(() {
      _windowTimer?.cancel();
      _windowTimer = null;
    });

    ref.listen<double>(coinsProvider, (_, next) {
      final clockNow = ref.read(clockProvider).now();
      final elapsedByClock = _lastEmitClock != null
          ? clockNow.difference(_lastEmitClock!)
          : null;

      if (_windowTimer == null ||
          (elapsedByClock != null && elapsedByClock >= _throttleWindow)) {
        _windowTimer?.cancel();
        _windowTimer = null;
        _pendingCoins = null;
        _emit(next, clockNow);
        _startWindow();
      } else {
        _pendingCoins = next;
      }
    });

    return ref.read(coinsProvider);
  }

  void _emit(double value, DateTime clockNow) {
    _lastEmitClock = clockNow;
    if (value != state) {
      state = value;
    }
  }

  void _startWindow() {
    _windowTimer = Timer(_throttleWindow, () {
      _windowTimer = null;
      final pending = _pendingCoins;
      _pendingCoins = null;
      if (pending != null && pending != state) {
        _emit(pending, ref.read(clockProvider).now());
        _startWindow();
      }
    });
  }
}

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
  final controller = ref.read(gameControllerProvider.notifier);
  return GameEngine.calculateInstantCashAmount(
    ref.read(gameControllerProvider),
    baseCps: controller.cachedBaseCps,
    permanentMultiplier: controller.cachedPermanentMultiplier,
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
  final controller = ref.read(gameControllerProvider.notifier);

  // Use boostActive to ensure recomputation the exact second a boost expires.
  final effectiveNow = boostActive ? now : now;
  assert(rateKey.$5 == state.isPro);
  return GameEngine.calculateEffectiveCps(
    state,
    effectiveNow,
    baseCps: controller.cachedBaseCps,
    permanentMultiplier: controller.cachedPermanentMultiplier,
  );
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
