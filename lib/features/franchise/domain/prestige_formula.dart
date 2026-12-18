import 'dart:math' as math;

/// Lifetime-based prestige/franchise formula.
abstract final class PrestigeFormula {
  static const double coinsPerPointScale = 1e6;
  static const double bonusPerPoint = 0.10;

  /// Total cumulative franchise points unlocked by [lifetimeCoins].
  ///
  /// Uses `floor(sqrt(lifetimeCoins / coinsPerPointScale))` so many short
  /// runs cannot out-earn one long run.
  static int totalPointsFor(double lifetimeCoins) =>
      (lifetimeCoins.isFinite && lifetimeCoins >= coinsPerPointScale)
      ? math.sqrt(lifetimeCoins / coinsPerPointScale).floor()
      : 0;

  /// Additional franchise points earnable on reset given [lifetimeCoins]
  /// and [alreadyOwnedPoints].
  static int calculateEarnablePoints(
    double lifetimeCoins,
    int alreadyOwnedPoints,
  ) => math.max(0, totalPointsFor(lifetimeCoins) - alreadyOwnedPoints);

  /// Minimum lifetime coins required to unlock [totalPoints] franchise points.
  static double coinsRequiredForTotalPoints(int totalPoints) {
    if (totalPoints <= 0) return 0.0;
    return totalPoints * totalPoints * coinsPerPointScale;
  }

  /// Permanent income multiplier granted by total franchise points.
  static double permanentMultiplier(int totalFranchisePoints) {
    if (totalFranchisePoints <= 0) return 1.0;
    return 1.0 + bonusPerPoint * totalFranchisePoints;
  }
}
