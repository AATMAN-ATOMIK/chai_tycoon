import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/core/constants/storage_keys.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/ads/fake_ads_service.dart';
import 'package:chai_tycoon/core/services/analytics/fake_analytics_service.dart';
import 'package:chai_tycoon/core/services/purchases/fake_purchase_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/domain/offline_calculator.dart';
import 'package:chai_tycoon/features/game/presentation/combo_provider.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/game/presentation/game_providers.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_definition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameController with FakeClock and MemoryStorageService', () {
    late FakeClock clock;
    late MemoryStorageService storage;
    late FakeAdsService ads;
    late FakeAnalyticsService analytics;
    late FakePurchaseService purchases;
    late ProviderContainer container;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0));
      storage = MemoryStorageService();
      ads = FakeAdsService();
      analytics = FakeAnalyticsService();
      purchases = FakePurchaseService();
      container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          adsServiceProvider.overrideWithValue(ads),
          analyticsServiceProvider.overrideWithValue(analytics),
          purchaseServiceProvider.overrideWithValue(purchases),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: clock.now()).copyWith(coins: 20),
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('tap adds coins and increments isolated combo without saving combo in GameState', () {
      final controller = container.read(gameControllerProvider.notifier);

      controller.tap();

      expect(container.read(comboProvider), 1);
      // Combo 1 grants +5% tap bonus: 1.0 * 1.05 = 1.05
      expect(container.read(coinsProvider), closeTo(21.05, 1e-9));
      expect(container.read(gameControllerProvider).totalTaps, 1);
      expect(
        container.read(gameControllerProvider).totalCoinsForPrestige,
        closeTo(1.05, 1e-9),
      );
      expect(
        container.read(gameControllerProvider).toJson().containsKey('combo'),
        isFalse,
      );
    });

    test('buyUpgrade deducts coins, updates cpsProvider, and updates canAffordProvider', () {
      final controller = container.read(gameControllerProvider.notifier);

      expect(
        container.read(canAffordProvider(UpgradeCatalog.betterStoveId)),
        isTrue,
      );

      final bought = controller.buyUpgrade(
        UpgradeCatalog.betterStoveId,
        mode: BuyMode.x1,
      );
      expect(bought, isTrue);
      expect(container.read(coinsProvider), closeTo(5.0, 1e-9));
      expect(container.read(cpsProvider), closeTo(1.0, 1e-9));
      expect(container.read(gameControllerProvider).totalUpgradesBought, 1);
      expect(
        container.read(canAffordProvider(UpgradeCatalog.betterStoveId)),
        isFalse,
      );
    });

    test('tickNow adds cps * dt based on FakeClock elapsed time', () {
      final controller = container.read(gameControllerProvider.notifier);
      controller.buyUpgrade(UpgradeCatalog.betterStoveId);
      expect(container.read(coinsProvider), closeTo(5.0, 1e-9));

      clock.advance(const Duration(milliseconds: 500));
      controller.tickNow();

      expect(container.read(coinsProvider), closeTo(5.5, 1e-9));
      expect(
        container.read(gameControllerProvider).totalCoinsForPrestige,
        closeTo(0.5, 1e-9),
      );
    });

    test(
      'ad boost stores absolute boostExpiresAt and survives save/reload',
      () async {
        final controller = container.read(gameControllerProvider.notifier);
        controller.buyUpgrade(UpgradeCatalog.betterStoveId);

        final activated = await controller.activateAdBoost();
        expect(activated, isTrue);
        expect(
          container.read(boostRemainingProvider),
          const Duration(minutes: 10),
        );
        expect(container.read(cpsProvider), closeTo(2.0, 1e-9));

        // Advance 4 minutes -> 6 minutes remaining.
        clock.advance(const Duration(minutes: 4));
        await controller.saveNow();

        final reloaded = await container
            .read(gameSaveRepositoryProvider)
            .load(fallbackNow: clock.now());
        expect(reloaded, isNotNull);
        expect(
          reloaded!.boostExpiresAt!.difference(clock.now()),
          const Duration(minutes: 6),
        );
      },
    );

    test('claimDoubleOfflineBonus pays out once, ignores prestige, and blocks repeat claims', () async {
      final offlineContainer = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          adsServiceProvider.overrideWithValue(ads),
          analyticsServiceProvider.overrideWithValue(analytics),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: clock.now()).copyWith(
              coins: 500,
              totalCoinsEarnedAllTime: 500,
              totalCoinsForPrestige: 500,
            ),
          ),
          initialOfflineEarningsProvider.overrideWithValue(
            const OfflineEarningsResult(
              awayDuration: Duration(minutes: 10),
              cappedDuration: Duration(minutes: 10),
              earnedCoins: 250,
              shouldShowDialog: true,
            ),
          ),
        ],
      );
      addTearDown(offlineContainer.dispose);

      final controller = offlineContainer.read(gameControllerProvider.notifier);
      expect(controller.pendingOfflineBonus, 250);

      final firstClaim = await controller.claimDoubleOfflineBonus();
      expect(firstClaim, isTrue);
      expect(controller.pendingOfflineBonus, isNull);
      expect(offlineContainer.read(coinsProvider), closeTo(750, 1e-9));
      expect(
        offlineContainer.read(gameControllerProvider).totalCoinsEarnedAllTime,
        closeTo(750, 1e-9),
      );
      expect(
        offlineContainer.read(gameControllerProvider).totalCoinsForPrestige,
        closeTo(500, 1e-9),
      );
      expect(ads.showCount, 1);

      // Second claim must fail without showing another ad or adding coins.
      final secondClaim = await controller.claimDoubleOfflineBonus();
      expect(secondClaim, isFalse);
      expect(ads.showCount, 1);
      expect(offlineContainer.read(coinsProvider), closeTo(750, 1e-9));
    });

    test('claimInstantCash ignores ad boost, enforces 30m cooldown, and persists across reload', () async {
      final controller = container.read(gameControllerProvider.notifier);
      controller.buyUpgrade(UpgradeCatalog.betterStoveId); // 1 base CPS
      await controller
          .activateAdBoost(); // 2x boost active -> effective CPS = 2
      ads.showCount = 0;

      expect(controller.isInstantCashAvailable, isTrue);
      expect(container.read(instantCashAmountProvider), closeTo(3600.0, 1e-9));

      final claimed = await controller.claimInstantCash();
      expect(claimed, isTrue);
      expect(ads.showCount, 1);
      // Earned 1h of base*perm CPS (3600), NOT boosted 7200; starting coins left = 5.
      expect(container.read(coinsProvider), closeTo(3605.0, 1e-9));
      expect(
        container.read(gameControllerProvider).totalCoinsForPrestige,
        closeTo(0.0, 1e-9),
      );
      expect(controller.isInstantCashAvailable, isFalse);
      expect(
        controller.instantCashCooldownRemaining,
        AppConstants.instantCashCooldown,
      );

      // Immediate second claim must fail before showing an ad.
      final secondClaim = await controller.claimInstantCash();
      expect(secondClaim, isFalse);
      expect(ads.showCount, 1);

      // Advance 15 min: still on cooldown, persists across reload.
      clock.advance(const Duration(minutes: 15));
      expect(
        controller.instantCashCooldownRemaining,
        const Duration(minutes: 15),
      );

      final reloaded = await container
          .read(gameSaveRepositoryProvider)
          .load(fallbackNow: clock.now());
      expect(
        reloaded!.instantCashAvailableAt!.difference(clock.now()),
        const Duration(minutes: 15),
      );

      // Advance remaining 15 min: off cooldown and claimable again.
      clock.advance(const Duration(minutes: 15));
      expect(controller.isInstantCashAvailable, isTrue);
      final thirdClaim = await controller.claimInstantCash();
      expect(thirdClaim, isTrue);
      expect(ads.showCount, 2);
    });

    test(
      'restorePurchases does not log pro_restored or save if already Pro',
      () async {
        purchases.purchased = true;
        final proContainer = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(storage),
            analyticsServiceProvider.overrideWithValue(analytics),
            purchaseServiceProvider.overrideWithValue(purchases),
            initialGameStateProvider.overrideWithValue(
              GameState.initial(now: clock.now()).copyWith(isPro: true),
            ),
          ],
        );
        addTearDown(proContainer.dispose);

        final controller = proContainer.read(gameControllerProvider.notifier);
        final result = await controller.restorePurchases();

        expect(result, isTrue);
        expect(analytics.events, isEmpty);
        expect(await storage.readString(StorageKeys.gameSave), isNull);
      },
    );

    test(
      'restorePurchases logs pro_restored and saves when not yet Pro',
      () async {
        purchases.purchased = true;
        final controller = container.read(gameControllerProvider.notifier);

        final result = await controller.restorePurchases();

        expect(result, isTrue);
        expect(container.read(gameControllerProvider).isPro, isTrue);
        expect(analytics.events.map((e) => e.name), ['pro_restored']);
        expect(await storage.readString(StorageKeys.gameSave), isNotNull);
      },
    );
  });
}
