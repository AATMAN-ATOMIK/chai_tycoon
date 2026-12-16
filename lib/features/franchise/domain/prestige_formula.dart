import 'dart:math' as math;

/// Isolated placeholder prestige/franchise formula for easy balancing later.
abstract final class PrestigeFormula {
  static const double coinsPerPointScale = 1e6;
  static const double bonusPerPoint = 0.10;

  /// Franchise points earned on reset from [totalCoinsThisRun].
  static int calculateEarnablePoints(double totalCoinsThisRun) {
    if (totalCoinsThisRun.isNaN ||
        totalCoinsThisRun.isInfinite ||
        totalCoinsThisRun < coinsPerPointScale) {
      return 0;
    }
    return math.sqrt(totalCoinsThisRun / coinsPerPointScale).floor();
  }

  /// Permanent income multiplier granted by total franchise points.
  static double permanentMultiplier(int totalFranchisePoints) {
    if (totalFranchisePoints <= 0) return 1.0;
    return 1.0 + bonusPerPoint * totalFranchisePoints;
  }
}
