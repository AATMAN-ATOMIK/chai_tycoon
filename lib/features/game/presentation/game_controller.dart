import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/supabase_config.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../cloud_save/data/cloud_sync_service.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';
import '../../leaderboard/domain/leaderboard_models.dart';
import '../../leaderboard/presentation/leaderboard_providers.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../upgrades/domain/upgrade_definition.dart';
import '../data/game_save_repository.dart';
import '../domain/game_engine.dart';
import '../domain/game_state.dart';
import '../domain/offline_calculator.dart';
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
  Timer? _cloudSyncTimer;
  Timer? _leaderboardTimer;
  late Duration _lastTickElapsed;
  late DateTime _lastSavedWallAt;
  DateTime? _pausedWallAt;
  bool _isPaused = false;
  double? _pendingOfflineBonus;
  bool _claimingOfflineBonus = false;
  late double _baseCps;
  late double _baseTapCoins;
  late double _permanentMultiplier;

  /// Whether the periodic tick and autosave timers are currently active.
  bool get areTimersActive =>
      (_tickTimer?.isActive ?? false) && (_autosaveTimer?.isActive ?? false);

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
    _lastTickElapsed = clock.elapsed;
    _pendingOfflineBonus =
        (initialOffline != null && initialOffline.earnedCoins > 0)
        ? initialOffline.earnedCoins
        : null;

    _startTimers();
    ref.onDispose(_stopTimers);

    final initialState = initial ?? GameState.initial(now: clock.now());
    _lastSavedWallAt = initialState.lastSavedAt;
    _recomputeDerivedRates(initialState);
    return initialState;
  }

  void _startTimers() {
    _stopTimers();
    _tickTimer = Timer.periodic(AppConstants.tickDuration, (_) => tickNow());
    _autosaveTimer = Timer.periodic(
      AppConstants.autosaveInterval,
      (_) => unawaited(saveNow()),
    );
    if (ref.read(supabaseConfiguredProvider)) {
      _cloudSyncTimer = Timer.periodic(
        SupabaseConfig.periodicSyncInterval,
        (_) => unawaited(syncCloudNow(trigger: CloudSyncTrigger.periodic)),
      );
      _leaderboardTimer = Timer.periodic(
        SupabaseConfig.leaderboardSubmitInterval,
        (_) => unawaited(submitScoreNow()),
      );
    }
  }

  void _stopTimers() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _autosaveTimer?.cancel();
    _autosaveTimer = null;
    _cloudSyncTimer?.cancel();
    _cloudSyncTimer = null;
    _leaderboardTimer?.cancel();
    _leaderboardTimer = null;
  }

  void _recomputeDerivedRates(GameState target) {
    _baseCps = GameEngine.calculateBaseCps(target);
    _baseTapCoins = GameEngine.calculateBaseTapCoins(target);
    _permanentMultiplier = GameEngine.calculatePermanentMultiplier(target);
  }

  /// Advances simulation using monotonic elapsed time from the injectable [Clock].
  void tickNow() {
    final clock = ref.read(clockProvider);
    final elapsedNow = clock.elapsed;
    final delta = elapsedNow - _lastTickElapsed;
    _lastTickElapsed = elapsedNow;
    final elapsedMs = delta.inMilliseconds;
    if (elapsedMs <= 0) return;

    // Clamp single-tick delta so debugger pauses don't duplicate offline earnings.
    final dtSeconds = (elapsedMs / 1000.0).clamp(0.0, 1.0);
    final next = GameEngine.tick(
      state,
      dtSeconds: dtSeconds,
      now: clock.now(),
      baseCps: _baseCps,
      permanentMultiplier: _permanentMultiplier,
    );
    if (!identical(next, state)) {
      state = next;
    }
  }

  /// Saves immediately and pauses simulation/autosave timers on app backgrounding.
  ///
  /// Only pushes to cloud when [syncCloud] is true (app `paused`/`detached`),
  /// never on transient `inactive` events or the 10-second autosave timer.
  void handleAppBackgrounded({bool syncCloud = false}) {
    if (!_isPaused) {
      tickNow();
      _pausedWallAt = ref.read(clockProvider).now();
      _isPaused = true;
      _stopTimers();
    }
    unawaited(saveNow());
    if (syncCloud) {
      unawaited(syncCloudNow(trigger: CloudSyncTrigger.paused));
    }
  }

  /// Applies capped offline earnings on resume, resets tick timestamp, and restarts timers.
  OfflineEarningsResult? handleAppResumed() {
    final clock = ref.read(clockProvider);
    final now = clock.now();
    _lastTickElapsed = clock.elapsed;
    _startTimers();

    if (!_isPaused) return null;
    _isPaused = false;

    final awaySince = _pausedWallAt ?? _lastSavedWallAt;
    _pausedWallAt = null;

    // Ignore negative elapsed duration if the wall clock moved backwards.
    if (now.isBefore(awaySince)) {
      return null;
    }

    final offlineCps = GameEngine.calculateOfflineCps(
      state,
      baseCps: _baseCps,
      permanentMultiplier: _permanentMultiplier,
    );
    final result = OfflineCalculator.calculate(
      lastSavedAt: awaySince,
      now: now,
      cps: offlineCps,
    );

    if (result.earnedCoins > 0) {
      state = GameEngine.applyOfflineEarnings(
        state,
        earnedCoins: result.earnedCoins,
        now: now,
      );
      _lastSavedWallAt = now;
    }

    if (result.shouldShowDialog) {
      _pendingOfflineBonus = result.earnedCoins;
      ref.read(pendingOfflineEarningsProvider.notifier).present(result);
    }
    return result;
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
    final settings = ref.read(settingsControllerProvider);
    if (settings.soundEnabled) {
      unawaited(ref.read(audioServiceProvider).playTap());
    }
    if (settings.hapticsEnabled) {
      unawaited(ref.read(hapticsServiceProvider).lightImpact());
    }
  }

  bool buyUpgrade(String upgradeId, {BuyMode mode = BuyMode.x1}) {
    final next = GameEngine.buyUpgrade(state, upgradeId: upgradeId, mode: mode);
    if (identical(next, state)) return false;

    _recomputeDerivedRates(next);
    state = next;
    final settings = ref.read(settingsControllerProvider);
    if (settings.soundEnabled) {
      unawaited(ref.read(audioServiceProvider).playUpgrade());
    }
    if (settings.hapticsEnabled) {
      unawaited(ref.read(hapticsServiceProvider).mediumImpact());
    }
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
    if (ref.read(settingsControllerProvider).soundEnabled) {
      unawaited(ref.read(audioServiceProvider).playCoin());
    }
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
    unawaited(syncCloudNow(trigger: CloudSyncTrigger.proPurchase));
    return true;
  }

  Future<bool> restorePurchases() async {
    final restored = await ref.read(purchaseServiceProvider).restorePurchases();
    final verified = await ref
        .read(purchaseServiceProvider)
        .verifyProEntitlement();
    final effectiveIsPro = verified ?? restored;

    final next = GameEngine.setPro(state, isPro: effectiveIsPro);
    if (!identical(next, state)) {
      _recomputeDerivedRates(next);
      state = next;
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logEvent(effectiveIsPro ? 'pro_restored' : 'pro_revoked'),
      );
      await saveNow();
      unawaited(syncCloudNow(trigger: CloudSyncTrigger.proPurchase));
    }
    return effectiveIsPro;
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
      if (ref.read(settingsControllerProvider).soundEnabled) {
        unawaited(ref.read(audioServiceProvider).playCoin());
      }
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
    unawaited(syncCloudNow(trigger: CloudSyncTrigger.franchise));
    unawaited(submitScoreNow(isFranchiseEvent: true));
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
    if (ref.read(settingsControllerProvider).soundEnabled) {
      unawaited(ref.read(audioServiceProvider).playCoin());
    }
    return true;
  }

  /// Replaces current in-memory state from an external source (e.g. cloud save
  /// or account switch), recomputing derived rates and persisting locally.
  Future<void> applyExternalState(GameState next) async {
    ref.read(comboProvider.notifier).reset();
    _recomputeDerivedRates(next);
    state = next;
    _lastSavedWallAt = next.lastSavedAt;
    await saveNow();
  }

  /// Re-verifies Pro entitlement against the store on launch so cloud saves can
  /// never grant Pro status on their own.
  Future<void> verifyProEntitlementOnLaunch() async {
    final verified = await ref
        .read(cloudSyncServiceProvider)
        .resolveVerifiedIsPro(currentLocalIsPro: state.isPro, fromCloud: false);
    final next = GameEngine.setPro(state, isPro: verified);
    if (!identical(next, state)) {
      _recomputeDerivedRates(next);
      state = next;
      await saveNow();
    }
  }

  /// First sign-in reconciliation:
  /// - If no cloud save exists, uploads the local save.
  /// - If a cloud save exists, runs conflict resolution (higher progress wins
  ///   automatically; close or diverging saves present the choice dialog).
  Future<CloudSyncOutcome> handlePostSignIn() async {
    final service = ref.read(cloudSyncServiceProvider);
    final outcome = await service.pullAndReconcile(
      local: state,
      uploadIfMissing: true,
    );
    await _handleCloudOutcome(service, outcome);
    return outcome;
  }

  /// Signs out, stops cloud sync, and clears cloud metadata while keeping the
  /// local save intact.
  Future<void> handleSignOut() async {
    await ref.read(authRepositoryProvider).signOut();
    ref.read(pendingSaveConflictProvider.notifier).clear();
    final service = ref.read(cloudSyncServiceProvider);
    await service.resetMetadata();
    if (!ref.mounted) return;
    ref.read(cloudSyncStatusProvider.notifier).update(service);
    ref.read(signInPromptDismissedProvider.notifier).reset();
  }

  /// Submits the player's current leaderboard score if eligible under throttling
  /// and rate-limit rules. Never throws or blocks gameplay.
  Future<ScoreSubmitResult> submitScoreNow({
    bool isFranchiseEvent = false,
  }) async {
    if (ref.read(authRepositoryProvider).currentUser == null) {
      return const ScoreSubmitResult(status: ScoreSubmitStatus.unauthorized);
    }
    return ref
        .read(leaderboardSubmitCoordinatorProvider)
        .submitIfEligible(state, isFranchiseEvent: isFranchiseEvent);
  }

  /// Pushes local progress to cloud if allowed by [trigger] and dirty state.
  Future<CloudSyncOutcome> syncCloudNow({
    CloudSyncTrigger trigger = CloudSyncTrigger.manual,
    bool force = false,
  }) async {
    if (ref.read(authRepositoryProvider).currentUser == null) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }
    final service = ref.read(cloudSyncServiceProvider);
    final outcome = await service.pushIfNeeded(
      state: state,
      trigger: trigger,
      force: force,
    );
    await _handleCloudOutcome(service, outcome);
    return outcome;
  }

  /// Pulls the current user's cloud save and reconciles with local progress.
  Future<CloudSyncOutcome> pullCloudSave({
    bool forceReplaceLocal = false,
    bool uploadIfMissing = false,
  }) async {
    final service = ref.read(cloudSyncServiceProvider);
    final outcome = await service.pullAndReconcile(
      local: state,
      forceReplaceLocal: forceReplaceLocal,
      uploadIfMissing: uploadIfMissing,
    );
    await _handleCloudOutcome(service, outcome);
    return outcome;
  }

  Future<void> resolveSaveConflictUseLocal(PendingSaveConflict conflict) async {
    final service = ref.read(cloudSyncServiceProvider);
    ref.read(pendingSaveConflictProvider.notifier).clear();
    final outcome = await service.resolveConflictUseLocal(
      local: state,
      conflict: conflict,
    );
    await _handleCloudOutcome(service, outcome);
  }

  Future<void> resolveSaveConflictUseRemote(
    PendingSaveConflict conflict,
  ) async {
    final service = ref.read(cloudSyncServiceProvider);
    ref.read(pendingSaveConflictProvider.notifier).clear();
    final outcome = await service.resolveConflictUseRemote(
      conflict: conflict,
      currentLocalIsPro: state.isPro,
    );
    await _handleCloudOutcome(service, outcome);
  }

  Future<void> _handleCloudOutcome(
    CloudSyncService service,
    CloudSyncOutcome outcome,
  ) async {
    if (!ref.mounted) return;
    ref.read(cloudSyncStatusProvider.notifier).update(service);
    switch (outcome.type) {
      case CloudSyncOutcomeType.appliedRemote:
        final remoteState = outcome.remoteState;
        if (remoteState != null) {
          await applyExternalState(remoteState);
        }
      case CloudSyncOutcomeType.needsUserChoice:
        final conflict = outcome.conflict;
        if (conflict != null) {
          ref.read(pendingSaveConflictProvider.notifier).present(conflict);
        }
      case CloudSyncOutcomeType.skipped:
      case CloudSyncOutcomeType.pushed:
      case CloudSyncOutcomeType.offline:
      case CloudSyncOutcomeType.error:
        break;
    }
  }

  Future<void> saveNow() async {
    try {
      final now = ref.read(clockProvider).now();
      final effectiveSavedAt = now.isBefore(_lastSavedWallAt)
          ? _lastSavedWallAt
          : now;
      _lastSavedWallAt = effectiveSavedAt;
      final stamped = state.copyWith(lastSavedAt: effectiveSavedAt);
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
