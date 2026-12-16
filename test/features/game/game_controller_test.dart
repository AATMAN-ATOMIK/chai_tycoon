import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/ads/fake_ads_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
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
    late ProviderContainer container;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0));
      storage = MemoryStorageService();
      ads = FakeAdsService();
      container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          adsServiceProvider.overrideWithValue(ads),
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
    });

    test('ad boost stores absolute boostExpiresAt and survives save/reload', () async {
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
    });
  });
}
