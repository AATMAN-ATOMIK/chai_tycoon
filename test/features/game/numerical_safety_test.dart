import 'dart:convert';
import 'dart:math' as math;

import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/storage/storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/achievements/domain/achievement_catalog.dart';
import 'package:chai_tycoon/features/game/domain/game_engine.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/domain/offline_calculator.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final class _ThrowingStorageService implements StorageService {
  @override
  Future<String?> readString(String key) async => null;

  @override
  Future<void> writeString(String key, String value) async {
    throw StateError('Simulated disk write failure');
  }

  @override
  Future<void> remove(String key) async {}
}

void main() {
  final now = DateTime.utc(2026, 1, 1, 12, 0);

  group('Phase 2 numerical safety', () {
    test(
      'engine clamps all coin counters at AppConstants.maxCoins (1e300)',
      () {
        final nearCap = GameState.initial(now: now).copyWith(
          coins: AppConstants.maxCoins,
          totalTaps: 50,
          totalCoinsThisRun: AppConstants.maxCoins,
          totalCoinsEarnedAllTime: AppConstants.maxCoins,
          totalCoinsForPrestige: AppConstants.maxCoins,
          upgradeLevels: const {UpgradeCatalog.betterStoveId: 1000},
        );

        final afterTick = GameEngine.tick(nearCap, dtSeconds: 1.0, now: now);
        expect(afterTick.coins, AppConstants.maxCoins);
        expect(afterTick.totalCoinsThisRun, AppConstants.maxCoins);
        expect(afterTick.totalCoinsEarnedAllTime, AppConstants.maxCoins);
        expect(afterTick.totalCoinsForPrestige, AppConstants.maxCoins);

        final afterTap = GameEngine.tap(nearCap, now: now, combo: 10);
        expect(afterTap.coins, AppConstants.maxCoins);
        expect(afterTap.totalCoinsEarnedAllTime, AppConstants.maxCoins);

        final afterCash = GameEngine.grantInstantCash(nearCap, now: now);
        expect(afterCash.coins, AppConstants.maxCoins);

        final afterAchievement = GameEngine.claimAchievement(
          nearCap,
          achievementId: AchievementCatalog.all.first.id,
        );
        expect(afterAchievement.coins, AppConstants.maxCoins);

        final afterOffline = GameEngine.applyOfflineEarnings(
          nearCap,
          earnedCoins: double.infinity,
          now: now,
        );
        expect(afterOffline.coins, AppConstants.maxCoins);
        expect(afterOffline.totalCoinsForPrestige, AppConstants.maxCoins);

        final offlineCalc = OfflineCalculator.calculate(
          lastSavedAt: now.subtract(const Duration(hours: 8)),
          now: now,
          cps: 1e299,
        );
        expect(offlineCalc.earnedCoins, AppConstants.maxCoins);
      },
    );

    test('GameState.fromJson sanitizes NaN, Infinity, and negatives to 0', () {
      final state = GameState.fromJson({
        'schemaVersion': 2,
        'coins': double.nan,
        'totalTaps': -5,
        'totalCoinsThisRun': double.infinity,
        'totalCoinsEarnedAllTime': -42.5,
        'totalCoinsForPrestige': double.negativeInfinity,
        'upgradeLevels': {UpgradeCatalog.betterStoveId: -3},
        'totalUpgradesBought': -10,
        'unspentFranchisePoints': -1,
        'spentFranchisePoints': -2,
        'franchiseCount': -4,
        'highestStallIndex': -1,
      }, fallbackNow: now);

      expect(state.coins, 0.0);
      expect(state.totalTaps, 0);
      expect(state.totalCoinsThisRun, 0.0);
      expect(state.totalCoinsEarnedAllTime, 0.0);
      expect(state.totalCoinsForPrestige, 0.0);
      expect(state.upgradeLevel(UpgradeCatalog.betterStoveId), 0);
      expect(state.totalUpgradesBought, 0);
      expect(state.unspentFranchisePoints, 0);
      expect(state.spentFranchisePoints, 0);
      expect(state.franchiseCount, 0);
      expect(state.highestStallIndex, 0);
    });

    test(
      'fuzz: NaN, Infinity, and invalid payloads never reach GameState or JSON',
      () {
        final rng = math.Random(12345);
        final nastyValues = <Object?>[
          double.nan,
          double.infinity,
          double.negativeInfinity,
          -1.0,
          -1e308,
          0.0,
          1e305,
          'not_a_number',
          null,
          true,
          1e100,
        ];

        for (var i = 0; i < 200; i++) {
          Object? pick() => nastyValues[rng.nextInt(nastyValues.length)];

          final rawJson = <String, dynamic>{
            'schemaVersion': pick(),
            'coins': pick(),
            'totalTaps': pick(),
            'totalCoinsThisRun': pick(),
            'totalCoinsEarnedAllTime': pick(),
            'totalCoinsForPrestige': pick(),
            'upgradeLevels': <String, dynamic>{
              UpgradeCatalog.betterStoveId: pick(),
            },
            'totalUpgradesBought': pick(),
            'unspentFranchisePoints': pick(),
            'spentFranchisePoints': pick(),
            'franchiseCount': pick(),
            'highestStallIndex': pick(),
            'isPro': pick(),
            'boostExpiresAtMs': pick(),
            'instantCashAvailableAtMs': pick(),
            'lastSavedAtMs': pick(),
          };

          final parsed = GameState.fromJson(rawJson, fallbackNow: now);
          expect(parsed.coins.isFinite, isTrue);
          expect(parsed.coins, greaterThanOrEqualTo(0.0));
          expect(parsed.coins, lessThanOrEqualTo(AppConstants.maxCoins));
          expect(parsed.totalCoinsThisRun.isFinite, isTrue);
          expect(parsed.totalCoinsEarnedAllTime.isFinite, isTrue);
          expect(parsed.totalCoinsForPrestige.isFinite, isTrue);

          // Constructor must also sanitize non-finite doubles.
          final direct = GameState(
            schemaVersion: 2,
            coins: double.nan,
            totalTaps: -1,
            totalCoinsThisRun: double.infinity,
            totalCoinsEarnedAllTime: double.negativeInfinity,
            totalCoinsForPrestige: 1e305,
            upgradeLevels: const {},
            totalUpgradesBought: -1,
            unspentFranchisePoints: -1,
            spentFranchisePoints: -1,
            franchisePerkLevels: const {},
            franchiseCount: -1,
            highestStallIndex: -1,
            isPro: false,
            boostExpiresAt: null,
            claimedAchievementIds: const {},
            lastSavedAt: now,
          );
          expect(direct.coins, 0.0);
          expect(direct.totalCoinsThisRun, 0.0);
          expect(direct.totalCoinsEarnedAllTime, 0.0);
          expect(direct.totalCoinsForPrestige, AppConstants.maxCoins);

          // jsonEncode must never throw.
          final encodedParsed = jsonEncode(parsed.toJson());
          final encodedDirect = jsonEncode(direct.toJson());
          expect(encodedParsed, isNotEmpty);
          expect(encodedDirect, isNotEmpty);
        }
      },
    );

    test(
      'saveNow catches storage errors without throwing unhandled exceptions',
      () async {
        final clock = FakeClock(now);
        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(_ThrowingStorageService()),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(gameControllerProvider.notifier);
        await expectLater(controller.saveNow(), completes);
      },
    );
  });
}
