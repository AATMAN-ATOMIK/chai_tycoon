import 'dart:math' as math;

import 'upgrade_definition.dart';

/// Resolved bulk-buy count and exact coin cost.
final class UpgradePurchaseQuote {
  const UpgradePurchaseQuote({
    required this.count,
    required this.cost,
  });

  final int count;
  final double cost;

  bool get canPurchase => count > 0;
}

/// Pure Dart calculator for geometric-progression upgrade pricing.
abstract final class UpgradeCalculator {
  /// Cost of buying 1 level from [currentLevel]: `baseCost * r^currentLevel`.
  static double singleLevelCost(UpgradeDefinition def, int currentLevel) {
    if (currentLevel < 0 || def.isMaxed(currentLevel)) {
      return double.infinity;
    }
    return def.baseCost * math.pow(def.costGrowthRate, currentLevel);
  }

  /// Exact geometric-series cost of buying [count] levels from [currentLevel].
  static double bulkCost(
    UpgradeDefinition def,
    int currentLevel,
    int count,
  ) {
    if (count <= 0) return 0;
    if (currentLevel < 0) return double.infinity;
    if (def.maxLevel != null && currentLevel + count > def.maxLevel!) {
      return double.infinity;
    }
    if (count == 1) {
      return singleLevelCost(def, currentLevel);
    }

    final r = def.costGrowthRate;
    final firstTerm = def.baseCost * math.pow(r, currentLevel);
    if ((r - 1.0).abs() < 1e-12) {
      return firstTerm * count;
    }
    return firstTerm * (math.pow(r, count) - 1.0) / (r - 1.0);
  }

  /// Maximum affordable levels from [currentLevel] given [availableCoins].
  static int maxAffordableCount(
    UpgradeDefinition def,
    int currentLevel,
    double availableCoins,
  ) {
    if (availableCoins.isNaN ||
        availableCoins.isInfinite ||
        availableCoins <= 0 ||
        currentLevel < 0 ||
        def.isMaxed(currentLevel)) {
      return 0;
    }

    final cap = def.maxLevel != null ? def.maxLevel! - currentLevel : null;
    final firstCost = singleLevelCost(def, currentLevel);
    if (firstCost > availableCoins) {
      return 0;
    }

    final r = def.costGrowthRate;
    int estimate;
    if ((r - 1.0).abs() < 1e-12) {
      estimate = (availableCoins / firstCost).floor();
    } else {
      final ratio = 1.0 + (availableCoins * (r - 1.0)) / firstCost;
      estimate = ratio <= 1.0
          ? 0
          : (math.log(ratio) / math.log(r)).floor();
    }

    if (cap != null && estimate > cap) {
      estimate = cap;
    }

    // Correct any off-by-one from floating-point log precision.
    while (estimate > 0 &&
        bulkCost(def, currentLevel, estimate) > availableCoins) {
      estimate--;
    }
    while ((cap == null || estimate < cap) &&
        bulkCost(def, currentLevel, estimate + 1) <= availableCoins) {
      estimate++;
    }

    return estimate;
  }

  /// Computes the purchase count and cost for [mode] against [availableCoins].
  static UpgradePurchaseQuote quotePurchase(
    UpgradeDefinition def,
    int currentLevel,
    double availableCoins,
    BuyMode mode,
  ) {
    if (def.isMaxed(currentLevel)) {
      return const UpgradePurchaseQuote(count: 0, cost: double.infinity);
    }

    final remainingLevels =
        def.maxLevel != null ? def.maxLevel! - currentLevel : null;

    switch (mode) {
      case BuyMode.x1:
        final cost = singleLevelCost(def, currentLevel);
        final affordable = availableCoins >= cost;
        return UpgradePurchaseQuote(count: affordable ? 1 : 0, cost: cost);
      case BuyMode.x10:
        final target = remainingLevels != null && remainingLevels < 10
            ? remainingLevels
            : 10;
        final cost = bulkCost(def, currentLevel, target);
        final affordable = target > 0 && availableCoins >= cost;
        return UpgradePurchaseQuote(
          count: affordable ? target : 0,
          cost: cost,
        );
      case BuyMode.max:
        final count = maxAffordableCount(def, currentLevel, availableCoins);
        if (count <= 0) {
          return UpgradePurchaseQuote(
            count: 0,
            cost: singleLevelCost(def, currentLevel),
          );
        }
        return UpgradePurchaseQuote(
          count: count,
          cost: bulkCost(def, currentLevel, count),
        );
    }
  }
}
