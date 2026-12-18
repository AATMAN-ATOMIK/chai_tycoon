import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../upgrades/domain/upgrade_definition.dart';
import '../data/game_save_repository.dart';
import '../domain/game_engine.dart';
import '../domain/game_state.dart';
import 'combo_provider.dart';
import 'game_providers.dart';

final gameSaveRepositoryProvider = Provider<GameSaveRepository>(
  (ref) => GameSaveRepository(ref.watch(storageServiceProvider)),
);

/// Overridden in `bootstrap.dart` (or tests) with preloaded save state.
final initialGameStateProvider = Provider<GameState?>((ref) => null);

/// Single mutator for [GameState]. Runs the 10 Hz simulation tick and 10s autosave.
final gameControllerProvider = NotifierProvider<GameController, GameState>(
  GameController.new,
);

final class GameController extends Notifier<GameState> {
  Timer? _tickTimer;
  Timer? _autosaveTimer;
  late DateTime _lastTickAt;
  double? _pendingOfflineBonus;
  bool _claimingOfflineBonus = false;
  late double _baseCps;
  late double _baseTapCoins;
  late double _permanentMultiplier;

  /// Cached base coins/sec (sum of CPS upgrades before multipliers).
  double get cachedBaseCps => _baseCps;

  /// Cached base coins/tap (before multipliers and combo).
  double get cachedBaseTapCoins => _baseTapCoins;

  /// Cached permanent multiplier (upgrades, prestige, perks, Pro; excludes ad boost).
  double get cachedPermanentMultiplier => _permanentMultiplier;

  /// Pending 2x offline bonus coins available for the current Welcome Back prompt.
  double? get pendingOfflineBonus => _pendingOfflineBonus;

  /// Remaining cooldown before Instant Cash can be claimed again.
  Duration get instantCashCooldownRemaining =>
      GameEngine.instantCashCooldownRemaining(
        state,
        ref.read(clockProvider).now(),
      );

  /// Whether Instant Cash is currently off cooldown.
  bool get isInstantCashAvailable =>
      GameEngine.isInstantCashAvailable(state, ref.read(clockProvider).now());

  @override
  GameState build() {
    final clock = ref.read(clockProvider);
    final initial = ref.read(initialGameStateProvider);
    final initialOffline = ref.read(initialOfflineEarningsProvider);
    _lastTickAt = clock.now();
    _pendingOfflineBonus =
        (initialOffline != null && initialOffline.earnedCoins > 0)
        ? initialOffline.earnedCoins
        : null;

    _tickTimer = Timer.periodic(AppConstants.tickDuration, (_) => tickNow());
    _autosaveTimer = Timer.periodic(
      AppConstants.autosaveInterval,
      (_) => unawaited(saveNow()),
    );

    ref.onDispose(() {
      _tickTimer?.cancel();
      _autosaveTimer?.cancel();
    });

    final initialState = initial ?? GameState.initial(now: _lastTickAt);
    _recomputeDerivedRates(initialState);
    return initialState;
  }

  void _recomputeDerivedRates(GameState target) {
    _baseCps = GameEngine.calculateBaseCps(target);
    _baseTapCoins = GameEngine.calculateBaseTapCoins(target);
    _permanentMultiplier = GameEngine.calculatePermanentMultiplier(target);
  }

  /// Advances simulation using elapsed time from the injectable [Clock].
  void tickNow() {
    final now = ref.read(clockProvider).now();
    final elapsedMs = now.difference(_lastTickAt).inMilliseconds;
    _lastTickAt = now;
    if (elapsedMs <= 0) return;

    // Clamp single-tick delta so debugger pauses don't duplicate offline earnings.
    final dtSeconds = (elapsedMs / 1000.0).clamp(0.0, 1.0);
    final next = GameEngine.tick(
      state,
      dtSeconds: dtSeconds,
      now: now,
      baseCps: _baseCps,
      permanentMultiplier: _permanentMultiplier,
    );
    if (!identical(next, state)) {
      state = next;
    }
  }

  void tap() {
    final now = ref.read(clockProvider).now();
    final combo = ref.read(comboProvider.notifier).registerTap();
    state = GameEngine.tap(
      state,
      now: now,
      combo: combo,
      baseTapCoins: _baseTapCoins,
      permanentMultiplier: _permanentMultiplier,
    );
    unawaited(ref.read(audioServiceProvider).playTap());
    unawaited(ref.read(hapticsServiceProvider).lightImpact());
  }

  bool buyUpgrade(String upgradeId, {BuyMode mode = BuyMode.x1}) {
    final next = GameEngine.buyUpgrade(state, upgradeId: upgradeId, mode: mode);
    if (identical(next, state)) return false;

    _recomputeDerivedRates(next);
    state = next;
    unawaited(ref.read(audioServiceProvider).playUpgrade());
    unawaited(ref.read(hapticsServiceProvider).mediumImpact());
    unawaited(
      ref.read(analyticsServiceProvider).logEvent('upgrade_bought', {
        'upgrade_id': upgradeId,
        'mode': mode.name,
      }),
    );
    return true;
  }

  Future<bool> activateAdBoost() async {
    final rewarded = await ref.read(adsServiceProvider).showRewardedAd();
    if (!rewarded) return false;

    final now = ref.read(clockProvider).now();
    final next = GameEngine.activateAdBoost(state, now: now);
    if (identical(next, state)) return false;

    state = next;
    unawaited(
      ref.read(analyticsServiceProvider).logEvent('ad_boost_activated'),
    );
    await saveNow();
    return true;
  }

  Future<bool> claimInstantCash() async {
    final nowBeforeAd = ref.read(clockProvider).now();
    if (!GameEngine.isInstantCashAvailable(state, nowBeforeAd) ||
        GameEngine.calculateInstantCashAmount(
              state,
              baseCps: _baseCps,
              permanentMultiplier: _permanentMultiplier,
            ) <=
            0) {
      return false;
    }

    final rewarded = await ref.read(adsServiceProvider).showRewardedAd();
    if (!rewarded) return false;

    final now = ref.read(clockProvider).now();
    final next = GameEngine.grantInstantCash(
      state,
      now: now,
      baseCps: _baseCps,
      permanentMultiplier: _permanentMultiplier,
    );
    if (identical(next, state)) return false;

    state = next;
    unawaited(ref.read(audioServiceProvider).playCoin());
    unawaited(
      ref.read(analyticsServiceProvider).logEvent('instant_cash_claimed'),
    );
    await saveNow();
    return true;
  }

  Future<bool> purchasePro() async {
    final ok = await ref.read(purchaseServiceProvider).purchasePro();
    if (!ok) return false;

    final next = GameEngine.unlockPro(state);
    if (!identical(next, state)) {
      _recomputeDerivedRates(next);
      state = next;
    }
    unawaited(ref.read(analyticsServiceProvider).logEvent('pro_unlocked'));
    await saveNow();
    return true;
  }

  Future<bool> restorePurchases() async {
    final restored = await ref.read(purchaseServiceProvider).restorePurchases();
    if (!restored) return false;

    final next = GameEngine.unlockPro(state);
    if (identical(next, state)) return true;

    _recomputeDerivedRates(next);
    state = next;
    unawaited(ref.read(analyticsServiceProvider).logEvent('pro_restored'));
    await saveNow();
    return true;
  }

  Future<bool> claimDoubleOfflineBonus() async {
    final bonusCoins = _pendingOfflineBonus;
    if (bonusCoins == null || bonusCoins <= 0 || _claimingOfflineBonus) {
      return false;
    }

    _claimingOfflineBonus = true;
    try {
      final rewarded = await ref.read(adsServiceProvider).showRewardedAd();
      if (!rewarded) return false;

      final pending = _pendingOfflineBonus;
      if (pending == null || pending <= 0) return false;
      _pendingOfflineBonus = null;

      final now = ref.read(clockProvider).now();
      state = GameEngine.applyOfflineEarnings(
        state,
        earnedCoins: pending,
        now: now,
        countsForPrestige: false,
      );
      unawaited(ref.read(audioServiceProvider).playCoin());
      unawaited(
        ref.read(analyticsServiceProvider).logEvent('offline_2x_claimed'),
      );
      await saveNow();
      return true;
    } finally {
      _claimingOfflineBonus = false;
    }
  }

  bool performFranchise() {
    final now = ref.read(clockProvider).now();
    final next = GameEngine.performFranchise(state, now: now);
    if (identical(next, state)) return false;

    ref.read(comboProvider.notifier).reset();
    _recomputeDerivedRates(next);
    state = next;
    unawaited(ref.read(analyticsServiceProvider).logEvent('franchise_reset'));
    unawaited(saveNow());
    return true;
  }

  bool buyFranchisePerk(String perkId) {
    final next = GameEngine.buyFranchisePerk(state, perkId: perkId);
    if (identical(next, state)) return false;
    _recomputeDerivedRates(next);
    state = next;
    return true;
  }

  bool claimAchievement(String achievementId) {
    final next = GameEngine.claimAchievement(
      state,
      achievementId: achievementId,
    );
    if (identical(next, state)) return false;

    state = next;
    unawaited(ref.read(audioServiceProvider).playCoin());
    return true;
  }

  Future<void> saveNow() async {
    try {
      final now = ref.read(clockProvider).now();
      final stamped = state.copyWith(lastSavedAt: now);
      state = stamped;
      await ref.read(gameSaveRepositoryProvider).save(stamped);
    } catch (error, stackTrace) {
      developer.log(
        'Failed to save game state',
        name: 'GameController',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
