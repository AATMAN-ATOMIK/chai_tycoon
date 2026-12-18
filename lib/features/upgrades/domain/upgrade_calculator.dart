import 'dart:math' as math;

import 'upgrade_definition.dart';

/// Resolved bulk-buy count and exact coin cost.
final class UpgradePurchaseQuote {
  const UpgradePurchaseQuote({required this.count, required this.cost});

  final int count;
  final double cost;

  bool get canPurchase => count > 0;
}

/// Pure Dart calculator for geometric-progression upgrade pricing.
abstract final class UpgradeCalculator {
  static const int _maxSafeCount = 1 << 50;

  /// Cost of buying 1 level from [currentLevel]: `baseCost * r^currentLevel`.
  ///
  /// Returns `double.infinity` if the level is invalid, maxed, or overflows.
  static double singleLevelCost(UpgradeDefinition def, int currentLevel) {
    if (currentLevel < 0 || def.isMaxed(currentLevel)) {
      return double.infinity;
    }
    final growth = math.pow(def.costGrowthRate, currentLevel).toDouble();
    if (!growth.isFinite) return double.infinity;
    final cost = def.baseCost * growth;
    return cost.isFinite ? cost : double.infinity;
  }

  /// Exact geometric-series cost of buying [count] levels from [currentLevel].
  ///
  /// Returns `double.infinity` if [count] exceeds `maxLevel` or overflows IEEE-754.
  static double bulkCost(UpgradeDefinition def, int currentLevel, int count) {
    if (count <= 0) return 0;
    if (currentLevel < 0) return double.infinity;
    if (def.maxLevel != null && currentLevel + count > def.maxLevel!) {
      return double.infinity;
    }
    if (count == 1) {
      return singleLevelCost(def, currentLevel);
    }

    final firstTerm = singleLevelCost(def, currentLevel);
    if (!firstTerm.isFinite) return double.infinity;

    final r = def.costGrowthRate;
    if ((r - 1.0).abs() < 1e-12) {
      final linear = firstTerm * count;
      return linear.isFinite ? linear : double.infinity;
    }

    final rPowCount = math.pow(r, count).toDouble();
    if (!rPowCount.isFinite) return double.infinity;

    final seriesFactor = (rPowCount - 1.0) / (r - 1.0);
    if (!seriesFactor.isFinite) return double.infinity;

    final total = firstTerm * seriesFactor;
    return total.isFinite ? total : double.infinity;
  }

  /// Maximum affordable levels from [currentLevel] given [availableCoins].
  ///
  /// Uses the closed-form logarithm estimate with ±1 correction and treats any
  /// non-finite cost (from `pow` overflow) as unaffordable.
  static int maxAffordableCount(
    UpgradeDefinition def,
    int currentLevel,
    double availableCoins,
  ) {
    if (!availableCoins.isFinite ||
        availableCoins <= 0 ||
        currentLevel < 0 ||
        def.isMaxed(currentLevel)) {
      return 0;
    }

    final cap = def.maxLevel != null ? def.maxLevel! - currentLevel : null;
    final firstCost = singleLevelCost(def, currentLevel);
    if (!firstCost.isFinite || firstCost > availableCoins) {
      return 0;
    }

    final r = def.costGrowthRate;
    int estimate;
    if ((r - 1.0).abs() < 1e-12) {
      final rawEstimate = availableCoins / firstCost;
      if (!rawEstimate.isFinite) return 0;
      estimate = rawEstimate >= _maxSafeCount
          ? _maxSafeCount
          : rawEstimate.floor();
    } else {
      final scaled = (availableCoins / firstCost) * (r - 1.0);
      final ratio = 1.0 + scaled;
      final double rawEstimate;
      if (ratio.isFinite && ratio > 1.0) {
        rawEstimate = math.log(ratio) / math.log(r);
      } else if (!ratio.isFinite) {
        rawEstimate =
            (math.log(availableCoins) -
                math.log(firstCost) +
                math.log(r - 1.0)) /
            math.log(r);
      } else {
        rawEstimate = 0.0;
      }
      if (!rawEstimate.isFinite || rawEstimate <= 0) {
        estimate = 0;
      } else {
        estimate = rawEstimate >= _maxSafeCount
            ? _maxSafeCount
            : rawEstimate.floor();
      }
    }

    if (cap != null && estimate > cap) {
      estimate = cap;
    }

    // Correct any off-by-one from floating-point log precision.
    while (estimate > 0) {
      final cost = bulkCost(def, currentLevel, estimate);
      if (cost.isFinite && cost <= availableCoins) break;
      estimate--;
    }
    while ((cap == null && estimate < _maxSafeCount) ||
        (cap != null && estimate < cap)) {
      final nextCost = bulkCost(def, currentLevel, estimate + 1);
      if (!nextCost.isFinite || nextCost > availableCoins) break;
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
    if (!availableCoins.isFinite ||
        availableCoins < 0 ||
        currentLevel < 0 ||
        def.isMaxed(currentLevel)) {
      return const UpgradePurchaseQuote(count: 0, cost: double.infinity);
    }

    final remainingLevels = def.maxLevel != null
        ? def.maxLevel! - currentLevel
        : null;

    switch (mode) {
      case BuyMode.x1:
        final cost = singleLevelCost(def, currentLevel);
        final affordable = cost.isFinite && availableCoins >= cost;
        return UpgradePurchaseQuote(count: affordable ? 1 : 0, cost: cost);
      case BuyMode.x10:
        final target = remainingLevels != null && remainingLevels < 10
            ? remainingLevels
            : 10;
        final cost = bulkCost(def, currentLevel, target);
        final affordable =
            target > 0 && cost.isFinite && availableCoins >= cost;
        return UpgradePurchaseQuote(count: affordable ? target : 0, cost: cost);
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
