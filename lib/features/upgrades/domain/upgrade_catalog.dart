import 'upgrade_definition.dart';

/// Data-driven catalog of all stall upgrades.
abstract final class UpgradeCatalog {
  static const String betterStoveId = 'better_stove';
  static const String chaiMasalaId = 'chai_masala';
  static const String helperRameshId = 'helper_ramesh';
  static const String deliveryBoyId = 'delivery_boy';
  static const String secondCartId = 'second_cart';
  static const String neonSignId = 'neon_sign';
  static const String brassKettleId = 'brass_kettle';
  static const String railwayKioskId = 'railway_kiosk';
  static const String collegeCanteenId = 'college_canteen';
  static const String franchiseBrandingId = 'franchise_branding';
  static const String itParkBarId = 'it_park_bar';
  static const String heritageTeahouseId = 'heritage_teahouse';
  static const String highwayDhabaId = 'highway_dhaba';
  static const String airportLoungeId = 'airport_lounge';
  static const String globalRoasteryId = 'global_roastery';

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
    UpgradeDefinition(
      id: brassKettleId,
      name: 'Brass Kettle',
      description: 'Artisan hand-beaten kettle pours richer cups per tap.',
      baseCost: 5000,
      costGrowthRate: 1.18,
      effectType: UpgradeEffectType.tap,
      effectPerLevel: 250,
      sortOrder: 6,
    ),
    UpgradeDefinition(
      id: railwayKioskId,
      name: 'Railway Kiosk',
      description: 'Serves dawn commuters at the bustling platform.',
      baseCost: 30000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 980,
      sortOrder: 7,
    ),
    UpgradeDefinition(
      id: collegeCanteenId,
      name: 'College Canteen',
      description: 'Keeps hostelers fueled through exam season.',
      baseCost: 270000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 7000,
      sortOrder: 8,
    ),
    UpgradeDefinition(
      id: franchiseBrandingId,
      name: 'Signature Branding',
      description:
          'Iconic kulhad cups boost all stall income by +15% per level.',
      baseCost: 500000,
      costGrowthRate: 1.75,
      effectType: UpgradeEffectType.incomeMultiplier,
      effectPerLevel: 0.15,
      maxLevel: 15,
      sortOrder: 9,
    ),
    UpgradeDefinition(
      id: itParkBarId,
      name: 'Tech Park Chai Bar',
      description: 'Supplies artisanal chai to busy software campuses.',
      baseCost: 2400000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 50000,
      sortOrder: 10,
    ),
    UpgradeDefinition(
      id: heritageTeahouseId,
      name: 'Heritage Teahouse',
      description: 'Marble tables, bun maska, and round-the-clock patrons.',
      baseCost: 22000000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 360000,
      sortOrder: 11,
    ),
    UpgradeDefinition(
      id: highwayDhabaId,
      name: 'Highway Chai Dhaba',
      description: '24/7 pit stop brewing clay-pot masala chai for travelers.',
      baseCost: 200000000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 2700000,
      sortOrder: 12,
    ),
    UpgradeDefinition(
      id: airportLoungeId,
      name: 'Airport Chai Lounge',
      description: 'Flagship terminal bar serving flyers before every flight.',
      baseCost: 1800000000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 21000000,
      sortOrder: 13,
    ),
    UpgradeDefinition(
      id: globalRoasteryId,
      name: 'Global Tea Estate',
      description:
          'Direct-trade Assam & Darjeeling estates supplying your empire.',
      baseCost: 16000000000,
      effectType: UpgradeEffectType.cps,
      effectPerLevel: 170000000,
      sortOrder: 14,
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
