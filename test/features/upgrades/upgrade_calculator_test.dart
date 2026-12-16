import 'dart:math' as math;

import 'package:chai_tycoon/features/upgrades/domain/upgrade_calculator.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final stove = UpgradeCatalog.byId(UpgradeCatalog.betterStoveId)!;
  final neonSign = UpgradeCatalog.byId(UpgradeCatalog.neonSignId)!;

  group('UpgradeCalculator', () {
    test('singleLevelCost follows baseCost * 1.15^level', () {
      expect(UpgradeCalculator.singleLevelCost(stove, 0), closeTo(15.0, 1e-9));
      expect(
        UpgradeCalculator.singleLevelCost(stove, 1),
        closeTo(15.0 * 1.15, 1e-9),
      );
      expect(
        UpgradeCalculator.singleLevelCost(stove, 5),
        closeTo(15.0 * math.pow(1.15, 5), 1e-9),
      );
    });

    test('bulkCost matches exact geometric sum of individual levels', () {
      var iterativeSum = 0.0;
      for (var level = 3; level < 13; level++) {
        iterativeSum += UpgradeCalculator.singleLevelCost(stove, level);
      }

      final formulaSum = UpgradeCalculator.bulkCost(stove, 3, 10);
      expect(formulaSum, closeTo(iterativeSum, 1e-6));
    });

    test('maxAffordableCount finds largest affordable level count', () {
      final costFor4 = UpgradeCalculator.bulkCost(stove, 0, 4);
      final costFor5 = UpgradeCalculator.bulkCost(stove, 0, 5);

      expect(UpgradeCalculator.maxAffordableCount(stove, 0, costFor4), 4);
      expect(
        UpgradeCalculator.maxAffordableCount(stove, 0, costFor5 - 0.01),
        4,
      );
      expect(UpgradeCalculator.maxAffordableCount(stove, 0, costFor5), 5);
      expect(UpgradeCalculator.maxAffordableCount(stove, 0, 14.99), 0);
    });

    test('respects Neon Sign maxLevel of 20 across x1, x10, and max', () {
      expect(neonSign.maxLevel, 20);
      expect(UpgradeCalculator.singleLevelCost(neonSign, 20), double.infinity);

      final quoteMax = UpgradeCalculator.quotePurchase(
        neonSign,
        17,
        1e12,
        BuyMode.max,
      );
      expect(quoteMax.count, 3);

      // At level 17, x10 clamps to remaining 3 levels to hit cap 20.
      final quoteX10 = UpgradeCalculator.quotePurchase(
        neonSign,
        17,
        1e12,
        BuyMode.x10,
      );
      expect(quoteX10.count, 3);
      expect(quoteX10.cost, closeTo(quoteMax.cost, 1e-6));
    });
  });
}
