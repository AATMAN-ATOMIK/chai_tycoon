/// How an upgrade contributes to stall economy.
enum UpgradeEffectType {
  cps,
  tap,
  incomeMultiplier,
}

/// Purchase quantity mode supported by the upgrades shop.
enum BuyMode {
  x1,
  x10,
  max,
}

/// Immutable data-driven definition of a stall upgrade.
final class UpgradeDefinition {
  const UpgradeDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.baseCost,
    required this.effectType,
    required this.effectPerLevel,
    required this.sortOrder,
    this.costGrowthRate = 1.15,
    this.maxLevel,
  });

  final String id;
  final String name;
  final String description;
  final double baseCost;
  final double costGrowthRate;
  final UpgradeEffectType effectType;

  /// For [UpgradeEffectType.incomeMultiplier], expressed as fractional bonus
  /// per level (e.g. 0.10 = +10% per level).
  final double effectPerLevel;
  final int? maxLevel;
  final int sortOrder;

  bool isMaxed(int currentLevel) =>
      maxLevel != null && currentLevel >= maxLevel!;
}
