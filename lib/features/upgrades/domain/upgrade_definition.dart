/// How an upgrade contributes to stall economy.
///
/// - [cps]: [UpgradeDefinition.effectPerLevel] adds flat base coins/sec per level.
/// - [tap]: [UpgradeDefinition.effectPerLevel] adds flat base coins/tap per level.
/// - [incomeMultiplier]: [UpgradeDefinition.effectPerLevel] adds a fractional
///   bonus per level, combined multiplicatively across multiplier upgrades as
///   `(1 + effectPerLevel * level)`.
enum UpgradeEffectType { cps, tap, incomeMultiplier }

/// Purchase quantity mode supported by the upgrades shop.
enum BuyMode { x1, x10, max }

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
  }) : assert(baseCost > 0, 'baseCost must be > 0'),
       assert(costGrowthRate >= 1.0, 'costGrowthRate must be >= 1.0'),
       assert(maxLevel == null || maxLevel > 0, 'maxLevel must be > 0'),
       assert(effectPerLevel >= 0, 'effectPerLevel must be >= 0');

  final String id;
  final String name;
  final String description;
  final double baseCost;
  final double costGrowthRate;
  final UpgradeEffectType effectType;

  /// Per-level magnitude interpreted according to [effectType]:
  /// - [UpgradeEffectType.cps]: additive base coins per second per level.
  /// - [UpgradeEffectType.tap]: additive base coins per tap per level.
  /// - [UpgradeEffectType.incomeMultiplier]: fractional income bonus per level
  ///   (e.g. `0.10` grants `+10%` per level, multiplied across upgrades).
  final double effectPerLevel;
  final int? maxLevel;
  final int sortOrder;

  bool isMaxed(int currentLevel) =>
      maxLevel != null && currentLevel >= maxLevel!;
}
