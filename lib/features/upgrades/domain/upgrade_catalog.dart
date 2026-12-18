import 'upgrade_definition.dart';

/// Data-driven catalog of all stall upgrades.
abstract final class UpgradeCatalog {
  static const String betterStoveId = 'better_stove';
  static const String chaiMasalaId = 'chai_masala';
  static const String helperRameshId = 'helper_ramesh';
  static const String deliveryBoyId = 'delivery_boy';
  static const String secondCartId = 'second_cart';
  static const String neonSignId = 'neon_sign';

  static const List<UpgradeDefinition> all = [
    UpgradeDefinition(
      id: betterStoveId,
      name: 'Better Stove',
      description: 'Faster boil increases passive coins per second.',
      baseCost: 15,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 1,
      sortOrder: 0,
    ),
    UpgradeDefinition(
      id: chaiMasalaId,
      name: 'Chai Masala',
      description: 'Signature spice blend boosts coins per tap.',
      baseCost: 25,
      effectType: UpgradeEffectType.tap,
      effectPerLevel: 1,
      sortOrder: 1,
    ),
    UpgradeDefinition(
      id: helperRameshId,
      name: 'Helper Ramesh',
      description: 'Pours cutting chai nonstop for steady CPS.',
      baseCost: 100,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 5,
      sortOrder: 2,
    ),
    UpgradeDefinition(
      id: deliveryBoyId,
      name: 'Delivery Boy',
      description: 'Delivers flasks across nearby offices.',
      baseCost: 600,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 25,
      sortOrder: 3,
    ),
    UpgradeDefinition(
      id: secondCartId,
      name: 'Second Cart',
      description: 'Expands onto the neighboring street corner.',
      baseCost: 3500,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 140,
      sortOrder: 4,
    ),
    UpgradeDefinition(
      id: neonSignId,
      name: 'Neon Sign',
      description: 'Attracts evening crowds for +10% total income per level.',
      baseCost: 2000,
      costGrowthRate: 1.55,
      effectType: UpgradeEffectType.incomeMultiplier,
      effectPerLevel: 0.10,
      maxLevel: 20,
      sortOrder: 5,
    ),
  ];

  static final Map<String, UpgradeDefinition> _byId = _buildIndex();

  static Map<String, UpgradeDefinition> _buildIndex() {
    assert(debugValidateCatalog(all));
    return {for (final upgrade in all) upgrade.id: upgrade};
  }

  /// Validates that [catalog] has unique IDs and strictly ascending `sortOrder`.
  static bool debugValidateCatalog(List<UpgradeDefinition> catalog) {
    final seenIds = <String>{};
    final seenSortOrders = <int>{};
    int? previousSortOrder;
    for (final def in catalog) {
      if (!seenIds.add(def.id)) {
        throw StateError('Duplicate upgrade id: ${def.id}');
      }
      if (!seenSortOrders.add(def.sortOrder)) {
        throw StateError(
          'Duplicate sortOrder ${def.sortOrder} on upgrade ${def.id}',
        );
      }
      if (previousSortOrder != null && def.sortOrder <= previousSortOrder) {
        throw StateError(
          'Upgrade ${def.id} sortOrder (${def.sortOrder}) must be strictly '
          'greater than previous ($previousSortOrder)',
        );
      }
      previousSortOrder = def.sortOrder;
    }
    return true;
  }

  static UpgradeDefinition? byId(String id) => _byId[id];
}
