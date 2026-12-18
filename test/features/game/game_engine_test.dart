import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/features/achievements/domain/achievement_catalog.dart';
import 'package:chai_tycoon/features/game/domain/game_engine.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12, 0);

  group('GameEngine Phase 1 economy rules', () {
    test('ad rewards and achievement rewards do not inflate totalCoinsForPrestige', () {
      var state = GameState.initial(now: now).copyWith(
        coins: 1000,
        totalTaps: 25,
        totalCoinsEarnedAllTime: 1000,
        totalCoinsForPrestige: 1000,
        upgradeLevels: const {UpgradeCatalog.betterStoveId: 10}, // 10 base CPS
      );

      // Activate ad boost -> effective CPS = 20, permanent CPS = 10.
      state = GameEngine.activateAdBoost(state, now: now);

      // Instant Cash uses permanent CPS (10 * 3600 = 36000) and skips prestige.
      state = GameEngine.grantInstantCash(state, now: now);
      expect(state.coins, closeTo(37000, 1e-9));
      expect(state.totalCoinsEarnedAllTime, closeTo(37000, 1e-9));
      expect(state.totalCoinsForPrestige, closeTo(1000, 1e-9));

      // Double offline bonus skips prestige.
      state = GameEngine.applyOfflineEarnings(
        state,
        earnedCoins: 5000,
        now: now,
        countsForPrestige: false,
      );
      expect(state.coins, closeTo(42000, 1e-9));
      expect(state.totalCoinsEarnedAllTime, closeTo(42000, 1e-9));
      expect(state.totalCoinsForPrestige, closeTo(1000, 1e-9));

      // Achievement reward skips prestige.
      state = GameEngine.claimAchievement(state, achievementId: 'first_pour');
      expect(state.coins, closeTo(42050, 1e-9));
      expect(state.totalCoinsEarnedAllTime, closeTo(42050, 1e-9));
      expect(state.totalCoinsForPrestige, closeTo(1000, 1e-9));

      // Natural offline earnings, tick, and tap DO increase totalCoinsForPrestige.
      state = GameEngine.applyOfflineEarnings(
        state,
        earnedCoins: 300,
        now: now,
      );
      expect(state.totalCoinsForPrestige, closeTo(1300, 1e-9));

      state = GameEngine.tick(state, dtSeconds: 1.0, now: now);
      expect(state.totalCoinsForPrestige, closeTo(1320, 1e-9));

      state = GameEngine.tap(state, now: now);
      expect(state.totalCoinsForPrestige, closeTo(1322, 1e-9));
    });

    test('totalUpgradesBought persists across franchise and drives achievement metric', () {
      var state = GameState.initial(now: now).copyWith(
        coins: 1e7,
        totalCoinsForPrestige: 1e6,
        totalCoinsEarnedAllTime: 1e6,
      );

      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x10,
      );
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.chaiMasalaId,
        mode: BuyMode.x1,
      );
      expect(state.totalUpgradesBought, 11);

      state = GameEngine.performFranchise(state, now: now);
      expect(state.upgradeLevels, isEmpty);
      expect(state.totalUpgradesBought, 11);

      state = state.copyWith(coins: 1e7);
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x10,
      );
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x1,
      );
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x1,
      );
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x1,
      );
      state = GameEngine.buyUpgrade(
        state,
        upgradeId: UpgradeCatalog.betterStoveId,
        mode: BuyMode.x1,
      );
      expect(state.upgradeLevel(UpgradeCatalog.betterStoveId), 14);
      expect(state.totalUpgradesBought, 25);

      final gearUp = AchievementCatalog.byId('gear_up')!;
      expect(GameEngine.achievementProgress(state, gearUp), 25);
    });

    test('calculatePermanentMultiplier applies incomeMultiplier upgrades generically and Neon Sign uses 1.55 growth', () {
      final neon = UpgradeCatalog.byId(UpgradeCatalog.neonSignId)!;
      expect(neon.baseCost, 2000);
      expect(neon.costGrowthRate, 1.55);
      expect(neon.maxLevel, 20);

      final state = GameState.initial(now: now)
          .copyWith(upgradeLevels: const {UpgradeCatalog.neonSignId: 4});
      expect(
        GameEngine.calculatePermanentMultiplier(state),
        closeTo(1.4, 1e-9),
      );
    });

    test('grantInstantCash sets and enforces 30 minute cooldown', () {
      final baseState = GameState.initial(now: now)
          .copyWith(upgradeLevels: const {UpgradeCatalog.betterStoveId: 5});

      final claimed = GameEngine.grantInstantCash(baseState, now: now);
      expect(claimed.coins, closeTo(5.0 * 3600, 1e-9));
      expect(
        claimed.instantCashAvailableAt,
        now.add(AppConstants.instantCashCooldown),
      );

      // Blocked before cooldown expires.
      final tooEarly = GameEngine.grantInstantCash(
        claimed,
        now: now.add(const Duration(minutes: 29, seconds: 59)),
      );
      expect(identical(tooEarly, claimed), isTrue);

      // Allowed right when cooldown expires.
      final onTime = GameEngine.grantInstantCash(
        claimed,
        now: now.add(AppConstants.instantCashCooldown),
      );
      expect(onTime.coins, closeTo(2 * 5.0 * 3600, 1e-9));
    });

    test('UpgradeCatalog integrity check passes for catalog and detects duplicates/order issues', () {
      expect(UpgradeCatalog.debugValidateCatalog(UpgradeCatalog.all), isTrue);

      const dupId = [
        UpgradeDefinition(
          id: 'a',
          name: 'A',
          description: 'A',
          baseCost: 10,
          effectType: UpgradeEffectType.cps,
          effectPerLevel: 1,
          sortOrder: 0,
        ),
        UpgradeDefinition(
          id: 'a',
          name: 'A2',
          description: 'A2',
          baseCost: 20,
          effectType: UpgradeEffectType.cps,
          effectPerLevel: 2,
          sortOrder: 1,
        ),
      ];
      expect(
        () => UpgradeCatalog.debugValidateCatalog(dupId),
        throwsStateError,
      );

      const badOrder = [
        UpgradeDefinition(
          id: 'a',
          name: 'A',
          description: 'A',
          baseCost: 10,
          effectType: UpgradeEffectType.cps,
          effectPerLevel: 1,
          sortOrder: 2,
        ),
        UpgradeDefinition(
          id: 'b',
          name: 'B',
          description: 'B',
          baseCost: 20,
          effectType: UpgradeEffectType.cps,
          effectPerLevel: 2,
          sortOrder: 1,
        ),
      ];
      expect(
        () => UpgradeCatalog.debugValidateCatalog(badOrder),
        throwsStateError,
      );
    });
  });
}
