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

    test('handles pow overflow and non-finite inputs safely', () {
      expect(UpgradeCalculator.singleLevelCost(stove, 10000), double.infinity);
      expect(UpgradeCalculator.bulkCost(stove, 100, 10000), double.infinity);
      expect(UpgradeCalculator.maxAffordableCount(stove, 10000, 1e300), 0);

      for (final mode in BuyMode.values) {
        expect(
          UpgradeCalculator.quotePurchase(
            stove,
            0,
            double.nan,
            mode,
          ).canPurchase,
          isFalse,
        );
        expect(
          UpgradeCalculator.quotePurchase(
            stove,
            0,
            double.infinity,
            mode,
          ).canPurchase,
          isFalse,
        );
        expect(
          UpgradeCalculator.quotePurchase(stove, 0, -10.0, mode).canPurchase,
          isFalse,
        );
      }
    });

    test('property: maxAffordableCount is always affordable and count+1 is not (or capped)', () {
      final rng = math.Random(42);
      const growthRates = [1.0, 1.01, 1.05, 1.15, 1.55, 2.5];

      for (var i = 0; i < 500; i++) {
        final r = growthRates[rng.nextInt(growthRates.length)];
        final maxLevel = rng.nextBool() ? (10 + rng.nextInt(200)) : null;
        final def = UpgradeDefinition(
          id: 'prop_$i',
          name: 'Prop $i',
          description: 'Property test upgrade',
          baseCost: 1.0 + rng.nextDouble() * 1e6,
          costGrowthRate: r,
          effectType: UpgradeEffectType.cps,
          effectPerLevel: 1.0,
          maxLevel: maxLevel,
          sortOrder: i,
        );
        final currentLevel = rng.nextInt(maxLevel ?? 3000);
        // For r == 1.0 with no maxLevel, keep coins within 1e12x baseCost so the
        // exact level count fits well inside IEEE-754 integer precision (< 2^50).
        final maxExp = (r == 1.0 && maxLevel == null) ? 18.0 : 300.0;
        final exp = rng.nextDouble() * maxExp;
        final coins = rng.nextBool() ? 0.0 : math.pow(10.0, exp).toDouble();
        if (!coins.isFinite) continue;

        final count = UpgradeCalculator.maxAffordableCount(
          def,
          currentLevel,
          coins,
        );
        expect(count, greaterThanOrEqualTo(0));

        if (count > 0) {
          final cost = UpgradeCalculator.bulkCost(def, currentLevel, count);
          expect(cost.isFinite, isTrue);
          expect(cost, lessThanOrEqualTo(coins));
        }

        final isCapped = maxLevel != null && currentLevel + count >= maxLevel;
        if (!isCapped) {
          final nextCost = UpgradeCalculator.bulkCost(
            def,
            currentLevel,
            count + 1,
          );
          expect(
            !nextCost.isFinite || nextCost > coins,
            isTrue,
            reason:
                'i=$i r=$r baseCost=${def.baseCost} level=$currentLevel '
                'maxLevel=$maxLevel coins=$coins count=$count nextCost=$nextCost',
          );
        }
      }
    });
  });
}
