import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/purchases/fake_purchase_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/achievements/domain/achievement_catalog.dart';
import 'package:chai_tycoon/features/franchise/domain/franchise_perk.dart';
import 'package:chai_tycoon/features/game/domain/game_engine.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/game/presentation/game_providers.dart';
import 'package:chai_tycoon/features/stall/domain/stall_location.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_definition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12, 0);

  group('Phase 3 performance optimizations', () {
    test('GameState.copyWith reuses unmodified collections via _raw while public constructor wraps defensively', () {
      final mutableUpgrades = <String, int>{UpgradeCatalog.betterStoveId: 2};
      final mutablePerks = <String, int>{FranchisePerkCatalog.quickStartId: 1};
      final mutableClaims = <String>{'first_pour'};

      final state = GameState(
        schemaVersion: GameState.currentSchemaVersion,
        coins: 100,
        totalTaps: 5,
        totalCoinsThisRun: 100,
        totalCoinsEarnedAllTime: 100,
        totalCoinsForPrestige: 100,
        upgradeLevels: mutableUpgrades,
        totalUpgradesBought: 2,
        unspentFranchisePoints: 0,
        spentFranchisePoints: 0,
        franchisePerkLevels: mutablePerks,
        franchiseCount: 0,
        highestStallIndex: 0,
        isPro: false,
        boostExpiresAt: null,
        claimedAchievementIds: mutableClaims,
        lastSavedAt: now,
      );

      // Mutating caller collections must not affect state.
      mutableUpgrades[UpgradeCatalog.betterStoveId] = 999;
      mutablePerks['extra'] = 5;
      mutableClaims.add('other');
      expect(state.upgradeLevel(UpgradeCatalog.betterStoveId), 2);
      expect(state.franchisePerkLevels.containsKey('extra'), isFalse);
      expect(state.claimedAchievementIds, {'first_pour'});

      // copyWith without replacing collections preserves exact collection instances.
      final next = state.copyWith(coins: 250);
      expect(identical(next.upgradeLevels, state.upgradeLevels), isTrue);
      expect(
        identical(next.franchisePerkLevels, state.franchisePerkLevels),
        isTrue,
      );
      expect(
        identical(next.claimedAchievementIds, state.claimedAchievementIds),
        isTrue,
      );
    });

    test('GameEngine returns identical state on no-op and precomputed overloads match', () {
      final capped = GameState.initial(now: now).copyWith(
        coins: AppConstants.maxCoins,
        totalCoinsThisRun: AppConstants.maxCoins,
        totalCoinsEarnedAllTime: AppConstants.maxCoins,
        totalCoinsForPrestige: AppConstants.maxCoins,
        highestStallIndex: StallLocations.all.length - 1,
        upgradeLevels: const {
          UpgradeCatalog.betterStoveId: 3,
          UpgradeCatalog.chaiMasalaId: 2,
          UpgradeCatalog.neonSignId: 4,
        },
        isPro: true,
      );

      expect(
        identical(GameEngine.tick(capped, dtSeconds: 0, now: now), capped),
        isTrue,
      );
      expect(
        identical(GameEngine.tick(capped, dtSeconds: 1, now: now), capped),
        isTrue,
      );
      expect(
        identical(
          GameEngine.buyUpgrade(capped, upgradeId: 'missing', mode: BuyMode.x1),
          capped,
        ),
        isTrue,
      );
      expect(identical(GameEngine.unlockPro(capped), capped), isTrue);
      final noPrestigeState = capped.copyWith(totalCoinsForPrestige: 0);
      expect(
        identical(
          GameEngine.performFranchise(noPrestigeState, now: now),
          noPrestigeState,
        ),
        isTrue,
      );
      expect(
        identical(
          GameEngine.buyFranchisePerk(capped, perkId: 'missing'),
          capped,
        ),
        isTrue,
      );
      expect(
        identical(
          GameEngine.claimAchievement(
            capped,
            achievementId: AchievementCatalog.all.first.id,
          ),
          capped,
        ),
        isTrue,
      );

      final sample = GameState.initial(now: now).copyWith(
        coins: 5000,
        upgradeLevels: const {
          UpgradeCatalog.betterStoveId: 5,
          UpgradeCatalog.chaiMasalaId: 3,
          UpgradeCatalog.neonSignId: 2,
        },
        unspentFranchisePoints: 4,
        franchisePerkLevels: const {FranchisePerkCatalog.goldenKettleId: 1},
        isPro: true,
        boostExpiresAt: now.add(const Duration(minutes: 5)),
      );

      final baseCps = GameEngine.calculateBaseCps(sample);
      final baseTap = GameEngine.calculateBaseTapCoins(sample);
      final permMult = GameEngine.calculatePermanentMultiplier(sample);

      expect(
        GameEngine.calculateEffectiveCps(
          sample,
          now,
          baseCps: baseCps,
          permanentMultiplier: permMult,
        ),
        closeTo(GameEngine.calculateEffectiveCps(sample, now), 1e-9),
      );
      expect(
        GameEngine.calculateTapCoins(
          sample,
          now,
          combo: 6,
          baseTapCoins: baseTap,
          permanentMultiplier: permMult,
        ),
        closeTo(GameEngine.calculateTapCoins(sample, now, combo: 6), 1e-9),
      );
      expect(
        GameEngine.calculateInstantCashAmount(
          sample,
          baseCps: baseCps,
          permanentMultiplier: permMult,
        ),
        closeTo(GameEngine.calculateInstantCashAmount(sample), 1e-9),
      );
    });

    test('GameController caches derived rates and recomputes on rate-changing actions', () async {
      final clock = FakeClock(now);
      final purchases = FakePurchaseService();
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(MemoryStorageService()),
          purchaseServiceProvider.overrideWithValue(purchases),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: now).copyWith(
              coins: 5000,
              totalCoinsForPrestige: 4e6,
              totalCoinsEarnedAllTime: 4e6,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      expect(controller.cachedBaseCps, 0.0);
      expect(controller.cachedBaseTapCoins, 1.0);
      expect(controller.cachedPermanentMultiplier, 1.0);

      controller.buyUpgrade(UpgradeCatalog.betterStoveId);
      controller.buyUpgrade(UpgradeCatalog.chaiMasalaId);
      expect(controller.cachedBaseCps, closeTo(1.0, 1e-9));
      expect(controller.cachedBaseTapCoins, closeTo(2.0, 1e-9));

      await controller.purchasePro();
      expect(controller.cachedPermanentMultiplier, closeTo(2.0, 1e-9));

      controller.performFranchise();
      expect(controller.cachedBaseCps, 0.0);
      expect(controller.cachedBaseTapCoins, 1.0);
      // 2 FP (1.2x) * Pro (2.0x) = 2.4x
      expect(controller.cachedPermanentMultiplier, closeTo(2.4, 1e-9));

      controller.buyFranchisePerk(FranchisePerkCatalog.goldenKettleId);
      // 2 FP (1.2x) * Kettle lv1 (1.5x) * Pro (2.0x) = 3.6x
      expect(controller.cachedPermanentMultiplier, closeTo(3.6, 1e-9));
    });

    test('_nextHighestStall advances incrementally and jumps multiple tiers cleanly', () {
      var state = GameState.initial(now: now);
      expect(state.highestStallIndex, 0);

      state = GameEngine.applyOfflineEarnings(
        state,
        earnedCoins: 999999,
        now: now,
      );
      expect(state.highestStallIndex, 0);

      state = GameEngine.applyOfflineEarnings(state, earnedCoins: 1, now: now);
      expect(state.highestStallIndex, 1);

      final jumped = GameEngine.applyOfflineEarnings(
        GameState.initial(now: now),
        earnedCoins: 1e9,
        now: now,
      );
      expect(jumped.highestStallIndex, 2);
    });

    testWidgets(
      'HUD reading coinDisplayProvider rebuilds at most ~10 times per second under rapid taps',
      (tester) async {
        final clock = FakeClock(now);
        var hudBuilds = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(clock),
              storageServiceProvider.overrideWithValue(MemoryStorageService()),
            ],
            child: MaterialApp(
              home: Consumer(
                builder: (context, ref, _) {
                  hudBuilds++;
                  final coins = ref.watch(coinDisplayProvider);
                  return Scaffold(
                    body: Column(
                      children: [
                        Text('Coins: ${coins.toStringAsFixed(0)}'),
                        TextButton(
                          onPressed: () =>
                              ref.read(gameControllerProvider.notifier).tap(),
                          child: const Text('Tap'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();
        hudBuilds = 0;

        // Simulate 50 rapid taps spread over 1 second (20ms apart = 50 Hz input).
        for (var i = 0; i < 50; i++) {
          await tester.tap(find.text('Tap'));
          await tester.pump(const Duration(milliseconds: 20));
        }
        // Flush any trailing window.
        await tester.pump(const Duration(milliseconds: 120));

        // Over 1 second of 50 Hz input, throttled HUD must stay around <= 12 rebuilds (~10 Hz).
        expect(hudBuilds, lessThanOrEqualTo(12));
        expect(hudBuilds, greaterThanOrEqualTo(5));
      },
    );
  });
}
