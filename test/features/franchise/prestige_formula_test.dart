import 'package:chai_tycoon/features/franchise/domain/franchise_perk.dart';
import 'package:chai_tycoon/features/franchise/domain/prestige_formula.dart';
import 'package:chai_tycoon/features/game/domain/game_engine.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrestigeFormula', () {
    test('calculates floor(sqrt(totalCoinsThisRun / 1e6))', () {
      expect(PrestigeFormula.calculateEarnablePoints(999999), 0);
      expect(PrestigeFormula.calculateEarnablePoints(1e6), 1);
      expect(PrestigeFormula.calculateEarnablePoints(4e6), 2);
      expect(PrestigeFormula.calculateEarnablePoints(9.9e6), 3);
    });

    test('computes permanent multiplier 1 + 0.1 * totalPoints', () {
      expect(PrestigeFormula.permanentMultiplier(0), closeTo(1.0, 1e-9));
      expect(PrestigeFormula.permanentMultiplier(5), closeTo(1.5, 1e-9));
      expect(PrestigeFormula.permanentMultiplier(12), closeTo(2.2, 1e-9));
    });
  });

  group('Franchise reset & perks', () {
    test('resets run stats while preserving lifetime stats and applying Quick Start', () {
      final now = DateTime.utc(2026, 1, 1, 12, 0);
      final before = GameState(
        schemaVersion: 1,
        coins: 500000,
        totalTaps: 320,
        totalCoinsThisRun: 4e6,
        totalCoinsEarnedAllTime: 9e6,
        upgradeLevels: const {UpgradeCatalog.betterStoveId: 12},
        unspentFranchisePoints: 2,
        spentFranchisePoints: 3,
        franchisePerkLevels: const {FranchisePerkCatalog.quickStartId: 1},
        franchiseCount: 1,
        highestStallIndex: 1,
        isPro: true,
        boostExpiresAt: null,
        claimedAchievementIds: const {'first_pour'},
        lastSavedAt: now,
      );

      final after = GameEngine.performFranchise(before, now: now);

      expect(after.totalCoinsThisRun, 0);
      expect(after.upgradeLevels, isEmpty);
      expect(after.coins, FranchisePerkCatalog.quickStartStartingCoins);
      expect(after.unspentFranchisePoints, 4); // 2 existing + 2 from 4M run
      expect(after.spentFranchisePoints, 3);
      expect(after.totalFranchisePoints, 7);
      expect(after.franchiseCount, 2);
      expect(after.totalTaps, 320);
      expect(after.totalCoinsEarnedAllTime, 9e6);
      expect(after.highestStallIndex, 1);
      expect(after.isPro, isTrue);
      expect(after.claimedAchievementIds, {'first_pour'});
    });

    test('Golden Kettle adds +50% income per level', () {
      final now = DateTime.utc(2026, 1, 1, 12, 0);
      final state = GameState(
        schemaVersion: 1,
        coins: 0,
        totalTaps: 0,
        totalCoinsThisRun: 0,
        totalCoinsEarnedAllTime: 0,
        upgradeLevels: const {UpgradeCatalog.betterStoveId: 1},
        unspentFranchisePoints: 10,
        spentFranchisePoints: 0,
        franchisePerkLevels: const {},
        franchiseCount: 0,
        highestStallIndex: 0,
        isPro: false,
        boostExpiresAt: null,
        claimedAchievementIds: const {},
        lastSavedAt: now,
      );

      final withKettle = GameEngine.buyFranchisePerk(
        state,
        perkId: FranchisePerkCatalog.goldenKettleId,
      );
      expect(
        withKettle.perkLevel(FranchisePerkCatalog.goldenKettleId),
        1,
      );
      expect(withKettle.unspentFranchisePoints, 8);
      expect(withKettle.spentFranchisePoints, 2);
      expect(withKettle.totalFranchisePoints, 10);
      // Permanent mult = franchise (1 + 0.1*10 = 2.0) * kettle (1.5) = 3.0
      expect(GameEngine.calculateEffectiveCps(withKettle, now), closeTo(3.0, 1e-9));
    });
  });
}
