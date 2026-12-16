/// Permanent perks purchased with franchise points.
final class FranchisePerk {
  const FranchisePerk({
    required this.id,
    required this.name,
    required this.description,
    required this.basePointCost,
    this.costIncrementPerLevel = 0,
    this.maxLevel,
  });

  final String id;
  final String name;
  final String description;
  final int basePointCost;
  final int costIncrementPerLevel;
  final int? maxLevel;

  bool isMaxed(int currentLevel) =>
      maxLevel != null && currentLevel >= maxLevel!;

  int costAtLevel(int currentLevel) {
    if (currentLevel < 0 || isMaxed(currentLevel)) return 0;
    return basePointCost + (currentLevel * costIncrementPerLevel);
  }
}

/// Data-driven catalog of franchise perks.
abstract final class FranchisePerkCatalog {
  static const String goldenKettleId = 'golden_kettle';
  static const String quickStartId = 'quick_start';

  static const double goldenKettleBonusPerLevel = 0.50;
  static const double quickStartStartingCoins = 10000.0;

  static const FranchisePerk goldenKettle = FranchisePerk(
    id: goldenKettleId,
    name: 'Golden Kettle',
    description: '+50% total income per level.',
    basePointCost: 2,
    costIncrementPerLevel: 2,
  );

  static const FranchisePerk quickStart = FranchisePerk(
    id: quickStartId,
    name: 'Quick Start',
    description: 'Begin every new franchise with 10K coins.',
    basePointCost: 3,
    maxLevel: 1,
  );

  static const List<FranchisePerk> all = [goldenKettle, quickStart];

  static final Map<String, FranchisePerk> _byId = {
    for (final perk in all) perk.id: perk,
  };

  static FranchisePerk? byId(String id) => _byId[id];
}
