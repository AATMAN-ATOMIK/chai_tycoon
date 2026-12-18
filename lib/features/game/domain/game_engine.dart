import '../../../core/constants/app_constants.dart';
import '../../achievements/domain/achievement_catalog.dart';
import '../../achievements/domain/achievement_definition.dart';
import '../../franchise/domain/franchise_perk.dart';
import '../../franchise/domain/prestige_formula.dart';
import '../../stall/domain/stall_location.dart';
import '../../upgrades/domain/upgrade_calculator.dart';
import '../../upgrades/domain/upgrade_catalog.dart';
import '../../upgrades/domain/upgrade_definition.dart';
import 'game_state.dart';

/// Pure Dart simulation engine and immutable state transition functions.
abstract final class GameEngine {
  static double calculateBaseCps(GameState state) {
    var total = 0.0;
    for (final def in UpgradeCatalog.all) {
      if (def.effectType == UpgradeEffectType.cps) {
        total += def.effectPerLevel * state.upgradeLevel(def.id);
      }
    }
    return total;
  }

  static double calculateBaseTapCoins(GameState state) {
    var total = AppConstants.baseTapCoins;
    for (final def in UpgradeCatalog.all) {
      if (def.effectType == UpgradeEffectType.tap) {
        total += def.effectPerLevel * state.upgradeLevel(def.id);
      }
    }
    return total;
  }

  /// Multiplier excluding temporary ad boost (used for permanent scaling & offline).
  static double calculatePermanentMultiplier(GameState state) {
    var upgradeMult = 1.0;
    for (final def in UpgradeCatalog.all) {
      if (def.effectType == UpgradeEffectType.incomeMultiplier) {
        final level = state.upgradeLevel(def.id);
        if (level > 0) {
          upgradeMult *= 1.0 + def.effectPerLevel * level;
        }
      }
    }

    final franchiseMult = PrestigeFormula.permanentMultiplier(
      state.totalFranchisePoints,
    );

    final kettleLevel = state.perkLevel(FranchisePerkCatalog.goldenKettleId);
    final kettleMult =
        1.0 + kettleLevel * FranchisePerkCatalog.goldenKettleBonusPerLevel;

    final proMult = state.isPro ? 2.0 : 1.0;

    return upgradeMult * franchiseMult * kettleMult * proMult;
  }

  static bool isBoostActive(GameState state, DateTime now) {
    final expiresAt = state.boostExpiresAt;
    return expiresAt != null && expiresAt.isAfter(now.toUtc());
  }

  static Duration boostRemaining(GameState state, DateTime now) {
    final expiresAt = state.boostExpiresAt;
    if (expiresAt == null) return Duration.zero;
    final diff = expiresAt.difference(now.toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  static double calculateTotalMultiplier(
    GameState state,
    DateTime now, {
    double? permanentMultiplier,
  }) {
    final adMult = isBoostActive(state, now) ? 2.0 : 1.0;
    return (permanentMultiplier ?? calculatePermanentMultiplier(state)) *
        adMult;
  }

  static double calculateEffectiveCps(
    GameState state,
    DateTime now, {
    double? baseCps,
    double? permanentMultiplier,
  }) {
    return (baseCps ?? calculateBaseCps(state)) *
        calculateTotalMultiplier(
          state,
          now,
          permanentMultiplier: permanentMultiplier,
        );
  }

  static double calculateOfflineCps(
    GameState state, {
    double? baseCps,
    double? permanentMultiplier,
  }) {
    return (baseCps ?? calculateBaseCps(state)) *
        (permanentMultiplier ?? calculatePermanentMultiplier(state));
  }

  static double calculateTapCoins(
    GameState state,
    DateTime now, {
    int combo = 0,
    double? baseTapCoins,
    double? permanentMultiplier,
  }) {
    final clampedCombo = combo.clamp(0, AppConstants.maxCombo);
    final comboMult = 1.0 + clampedCombo * AppConstants.comboBonusPerStack;
    return (baseTapCoins ?? calculateBaseTapCoins(state)) *
        calculateTotalMultiplier(
          state,
          now,
          permanentMultiplier: permanentMultiplier,
        ) *
        comboMult;
  }

  static GameState tick(
    GameState state, {
    required double dtSeconds,
    required DateTime now,
    double? baseCps,
    double? permanentMultiplier,
  }) {
    final clearExpiredBoost =
        state.boostExpiresAt != null && !isBoostActive(state, now);

    if (!dtSeconds.isFinite || dtSeconds <= 0) {
      return clearExpiredBoost
          ? state.copyWith(clearBoostExpiresAt: true)
          : state;
    }

    final earned =
        calculateEffectiveCps(
          state,
          now,
          baseCps: baseCps,
          permanentMultiplier: permanentMultiplier,
        ) *
        dtSeconds;
    if (earned.isNaN || earned <= 0) {
      return clearExpiredBoost
          ? state.copyWith(clearBoostExpiresAt: true)
          : state;
    }

    final nextCoins = _addCoins(state.coins, earned);
    final nextRun = _addCoins(state.totalCoinsThisRun, earned);
    final nextAllTime = _addCoins(state.totalCoinsEarnedAllTime, earned);
    final nextPrestige = _addCoins(state.totalCoinsForPrestige, earned);
    final nextStall = _nextHighestStall(state, nextAllTime);
    if (!clearExpiredBoost &&
        nextCoins == state.coins &&
        nextRun == state.totalCoinsThisRun &&
        nextAllTime == state.totalCoinsEarnedAllTime &&
        nextPrestige == state.totalCoinsForPrestige &&
        nextStall == state.highestStallIndex) {
      return state;
    }

    return state.copyWith(
      coins: nextCoins,
      totalCoinsThisRun: nextRun,
      totalCoinsEarnedAllTime: nextAllTime,
      totalCoinsForPrestige: nextPrestige,
      highestStallIndex: nextStall,
      clearBoostExpiresAt: clearExpiredBoost,
    );
  }

  static GameState tap(
    GameState state, {
    required DateTime now,
    int combo = 0,
    double? baseTapCoins,
    double? permanentMultiplier,
  }) {
    final earned = calculateTapCoins(
      state,
      now,
      combo: combo,
      baseTapCoins: baseTapCoins,
      permanentMultiplier: permanentMultiplier,
    );
    final nextAllTime = _addCoins(state.totalCoinsEarnedAllTime, earned);
    return state.copyWith(
      coins: _addCoins(state.coins, earned),
      totalTaps: state.totalTaps + 1,
      totalCoinsThisRun: _addCoins(state.totalCoinsThisRun, earned),
      totalCoinsEarnedAllTime: nextAllTime,
      totalCoinsForPrestige: _addCoins(state.totalCoinsForPrestige, earned),
      highestStallIndex: _nextHighestStall(state, nextAllTime),
    );
  }

  static GameState buyUpgrade(
    GameState state, {
    required String upgradeId,
    required BuyMode mode,
  }) {
    final def = UpgradeCatalog.byId(upgradeId);
    if (def == null) return state;

    final currentLevel = state.upgradeLevel(upgradeId);
    final quote = UpgradeCalculator.quotePurchase(
      def,
      currentLevel,
      state.coins,
      mode,
    );
    if (!quote.canPurchase) return state;

    final updatedLevels = Map<String, int>.from(state.upgradeLevels)
      ..[upgradeId] = currentLevel + quote.count;

    return state.copyWith(
      coins: _clampCoins(state.coins - quote.cost),
      upgradeLevels: updatedLevels,
      totalUpgradesBought: state.totalUpgradesBought + quote.count,
    );
  }

  static GameState activateAdBoost(
    GameState state, {
    required DateTime now,
    Duration duration = AppConstants.adBoostDuration,
  }) {
    if (duration <= Duration.zero) return state;
    final safeNow = now.toUtc();
    final base = isBoostActive(state, safeNow)
        ? state.boostExpiresAt!
        : safeNow;
    return state.copyWith(boostExpiresAt: base.add(duration));
  }

  /// Computes Instant Cash from base CPS and permanent multipliers (excluding temporary ad boost).
  static double calculateInstantCashAmount(
    GameState state, {
    Duration duration = AppConstants.instantCashDuration,
    double? baseCps,
    double? permanentMultiplier,
  }) {
    return calculateOfflineCps(
          state,
          baseCps: baseCps,
          permanentMultiplier: permanentMultiplier,
        ) *
        duration.inSeconds;
  }

  static bool isInstantCashAvailable(GameState state, DateTime now) {
    final availableAt = state.instantCashAvailableAt;
    return availableAt == null || !now.toUtc().isBefore(availableAt);
  }

  static Duration instantCashCooldownRemaining(GameState state, DateTime now) {
    final availableAt = state.instantCashAvailableAt;
    if (availableAt == null) return Duration.zero;
    final diff = availableAt.difference(now.toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }

  static GameState grantInstantCash(
    GameState state, {
    required DateTime now,
    Duration duration = AppConstants.instantCashDuration,
    Duration cooldown = AppConstants.instantCashCooldown,
    double? baseCps,
    double? permanentMultiplier,
  }) {
    final safeNow = now.toUtc();
    if (!isInstantCashAvailable(state, safeNow)) return state;

    final amount = calculateInstantCashAmount(
      state,
      duration: duration,
      baseCps: baseCps,
      permanentMultiplier: permanentMultiplier,
    );
    if (amount.isNaN || amount <= 0) return state;
    final nextAllTime = _addCoins(state.totalCoinsEarnedAllTime, amount);
    return state.copyWith(
      coins: _addCoins(state.coins, amount),
      totalCoinsThisRun: _addCoins(state.totalCoinsThisRun, amount),
      totalCoinsEarnedAllTime: nextAllTime,
      highestStallIndex: _nextHighestStall(state, nextAllTime),
      instantCashAvailableAt: safeNow.add(cooldown),
    );
  }

  static GameState unlockPro(GameState state) {
    if (state.isPro) return state;
    return state.copyWith(isPro: true);
  }

  /// Sets [GameState.isPro] directly from verified store entitlement state.
  static GameState setPro(GameState state, {required bool isPro}) {
    if (state.isPro == isPro) return state;
    return state.copyWith(isPro: isPro);
  }

  static GameState performFranchise(GameState state, {required DateTime now}) {
    final earnedPoints = PrestigeFormula.calculateEarnablePoints(
      state.totalCoinsForPrestige,
      state.totalFranchisePoints,
    );
    if (earnedPoints <= 0) return state;

    final hasQuickStart =
        state.perkLevel(FranchisePerkCatalog.quickStartId) > 0;
    final startingCoins = hasQuickStart
        ? FranchisePerkCatalog.quickStartStartingCoins
        : 0.0;

    return state.copyWith(
      coins: startingCoins,
      totalCoinsThisRun: 0.0,
      upgradeLevels: const <String, int>{},
      unspentFranchisePoints: state.unspentFranchisePoints + earnedPoints,
      franchiseCount: state.franchiseCount + 1,
      lastSavedAt: now.toUtc(),
    );
  }

  static GameState buyFranchisePerk(GameState state, {required String perkId}) {
    final perk = FranchisePerkCatalog.byId(perkId);
    if (perk == null) return state;

    final currentLevel = state.perkLevel(perkId);
    if (perk.isMaxed(currentLevel)) return state;

    final cost = perk.costAtLevel(currentLevel);
    if (cost <= 0 || state.unspentFranchisePoints < cost) return state;

    final updatedPerks = Map<String, int>.from(state.franchisePerkLevels)
      ..[perkId] = currentLevel + 1;

    return state.copyWith(
      unspentFranchisePoints: state.unspentFranchisePoints - cost,
      spentFranchisePoints: state.spentFranchisePoints + cost,
      franchisePerkLevels: updatedPerks,
    );
  }

  static double achievementProgress(
    GameState state,
    AchievementDefinition achievement,
  ) {
    return achievementProgressFromValues(
      achievement: achievement,
      totalTaps: state.totalTaps,
      totalCoinsEarnedAllTime: state.totalCoinsEarnedAllTime,
      totalUpgradesBought: state.totalUpgradesBought,
      franchiseCount: state.franchiseCount,
      highestStallIndex: state.highestStallIndex,
    );
  }

  /// Evaluates [achievement] progress from primitive metric values so UI
  /// listeners can select only the relevant fields without watching all of [GameState].
  static double achievementProgressFromValues({
    required AchievementDefinition achievement,
    required int totalTaps,
    required double totalCoinsEarnedAllTime,
    required int totalUpgradesBought,
    required int franchiseCount,
    required int highestStallIndex,
  }) {
    switch (achievement.metric) {
      case AchievementMetric.totalTaps:
        return totalTaps.toDouble();
      case AchievementMetric.totalCoinsEarnedAllTime:
        return totalCoinsEarnedAllTime;
      case AchievementMetric.totalUpgradesBought:
        return totalUpgradesBought.toDouble();
      case AchievementMetric.franchiseCount:
        return franchiseCount.toDouble();
      case AchievementMetric.highestStallIndex:
        return highestStallIndex.toDouble();
    }
  }

  static GameState claimAchievement(
    GameState state, {
    required String achievementId,
  }) {
    if (state.claimedAchievementIds.contains(achievementId)) return state;
    final achievement = AchievementCatalog.byId(achievementId);
    if (achievement == null) return state;
    if (achievementProgress(state, achievement) < achievement.target) {
      return state;
    }

    if (achievement.rewardCoins.isNaN || achievement.rewardCoins < 0) {
      return state;
    }

    final nextAllTime = _addCoins(
      state.totalCoinsEarnedAllTime,
      achievement.rewardCoins,
    );
    final nextClaimed = Set<String>.from(state.claimedAchievementIds)
      ..add(achievementId);

    return state.copyWith(
      coins: _addCoins(state.coins, achievement.rewardCoins),
      totalCoinsThisRun: _addCoins(
        state.totalCoinsThisRun,
        achievement.rewardCoins,
      ),
      totalCoinsEarnedAllTime: nextAllTime,
      highestStallIndex: _nextHighestStall(state, nextAllTime),
      claimedAchievementIds: nextClaimed,
    );
  }

  static GameState applyOfflineEarnings(
    GameState state, {
    required double earnedCoins,
    required DateTime now,
    bool countsForPrestige = true,
  }) {
    final safeNow = now.toUtc();
    if (earnedCoins.isNaN || earnedCoins <= 0) {
      if (safeNow == state.lastSavedAt) return state;
      return state.copyWith(lastSavedAt: safeNow);
    }
    final nextAllTime = _addCoins(state.totalCoinsEarnedAllTime, earnedCoins);
    return state.copyWith(
      coins: _addCoins(state.coins, earnedCoins),
      totalCoinsThisRun: _addCoins(state.totalCoinsThisRun, earnedCoins),
      totalCoinsEarnedAllTime: nextAllTime,
      totalCoinsForPrestige: countsForPrestige
          ? _addCoins(state.totalCoinsForPrestige, earnedCoins)
          : state.totalCoinsForPrestige,
      highestStallIndex: _nextHighestStall(state, nextAllTime),
      lastSavedAt: safeNow,
    );
  }

  static double _clampCoins(double value) {
    if (value.isNaN || value <= 0.0) return 0.0;
    if (!value.isFinite || value >= AppConstants.maxCoins) {
      return AppConstants.maxCoins;
    }
    return value;
  }

  static double _addCoins(double current, double delta) {
    final safeCurrent = _clampCoins(current);
    if (delta.isNaN || delta <= 0.0) return safeCurrent;
    if (!delta.isFinite) return AppConstants.maxCoins;
    final sum = safeCurrent + delta;
    if (!sum.isFinite || sum >= AppConstants.maxCoins) {
      return AppConstants.maxCoins;
    }
    return sum;
  }

  static int _nextHighestStall(GameState state, double totalCoinsAllTime) {
    var highest = state.highestStallIndex;
    final locations = StallLocations.all;
    if (highest >= locations.length - 1) return highest;
    if (totalCoinsAllTime < locations[highest + 1].unlockCoinsAllTime) {
      return highest;
    }
    while (highest + 1 < locations.length &&
        totalCoinsAllTime >= locations[highest + 1].unlockCoinsAllTime) {
      highest++;
    }
    return highest;
  }
}
