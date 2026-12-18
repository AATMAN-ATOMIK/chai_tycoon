import 'dart:convert';

import 'package:chai_tycoon/core/constants/storage_keys.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/features/franchise/domain/franchise_perk.dart';
import 'package:chai_tycoon/features/game/data/game_save_repository.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/domain/save_migration.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GameState save/load round trip', () {
    test('toJson and fromJson preserve all fields accurately', () {
      final savedAt = DateTime.utc(2026, 5, 10, 8, 30, 15);
      final boostExpires = DateTime.utc(2026, 5, 10, 8, 40, 15);
      final instantCashAvailable = DateTime.utc(2026, 5, 10, 9, 0, 15);

      final original = GameState(
        schemaVersion: GameState.currentSchemaVersion,
        coins: 12345.5,
        totalTaps: 420,
        totalCoinsThisRun: 90000,
        totalCoinsEarnedAllTime: 2500000,
        totalCoinsForPrestige: 2100000,
        upgradeLevels: const {
          UpgradeCatalog.betterStoveId: 5,
          UpgradeCatalog.neonSignId: 2,
        },
        totalUpgradesBought: 19,
        unspentFranchisePoints: 3,
        spentFranchisePoints: 2,
        franchisePerkLevels: const {FranchisePerkCatalog.goldenKettleId: 1},
        franchiseCount: 1,
        highestStallIndex: 1,
        isPro: true,
        boostExpiresAt: boostExpires,
        instantCashAvailableAt: instantCashAvailable,
        claimedAchievementIds: const {'first_pour', 'first_thousand'},
        lastSavedAt: savedAt,
      );

      final roundTripped = GameState.fromJson(
        original.toJson(),
        fallbackNow: DateTime.utc(2026, 1, 1),
      );

      expect(roundTripped, equals(original));
    });

    test(
      'GameSaveRepository saves and loads via MemoryStorageService',
      () async {
        final storage = MemoryStorageService();
        final repo = GameSaveRepository(storage);
        final now = DateTime.utc(2026, 6, 1, 10, 0);

        final state = GameState.initial(now: now).copyWith(
          coins: 777,
          totalTaps: 12,
          totalCoinsForPrestige: 500,
          totalUpgradesBought: 4,
          instantCashAvailableAt: now.add(const Duration(minutes: 30)),
          isPro: true,
        );

        await repo.save(state);
        final loaded = await repo.load(fallbackNow: now);

        expect(loaded, equals(state));
      },
    );

    test('GameSaveRepository returns null on corrupted JSON', () async {
      final storage = MemoryStorageService();
      await storage.writeString(StorageKeys.gameSave, '{not-valid-json');
      final repo = GameSaveRepository(storage);

      final loaded = await repo.load(fallbackNow: DateTime.utc(2026, 1, 1));
      expect(loaded, isNull);
    });

    test('SaveMigration migrates v1 payload to schema v2 defaults', () {
      final migrated = SaveMigration.migrate({
        'schemaVersion': 1,
        'coins': 100,
        'totalCoinsEarnedAllTime': 45000.0,
        'upgradeLevels': {
          UpgradeCatalog.betterStoveId: 7,
          UpgradeCatalog.chaiMasalaId: 3,
        },
      });
      expect(migrated['schemaVersion'], GameState.currentSchemaVersion);
      expect(migrated['totalUpgradesBought'], 10);
      expect(migrated['totalCoinsForPrestige'], 45000.0);
    });

    test(
      'GameState.fromJson and repository migrate v1 saves directly to v2',
      () async {
        final now = DateTime.utc(2026, 6, 1, 10, 0);
        final v1Json = <String, dynamic>{
          'schemaVersion': 1,
          'coins': 500.0,
          'totalTaps': 50,
          'totalCoinsThisRun': 1200.0,
          'totalCoinsEarnedAllTime': 85000.0,
          'upgradeLevels': {
            UpgradeCatalog.betterStoveId: 6,
            UpgradeCatalog.helperRameshId: 4,
          },
          'unspentFranchisePoints': 0,
          'spentFranchisePoints': 0,
          'franchisePerkLevels': <String, int>{},
          'franchiseCount': 0,
          'highestStallIndex': 0,
          'isPro': false,
          'boostExpiresAtMs': null,
          'claimedAchievementIds': <String>[],
          'lastSavedAtMs': now.millisecondsSinceEpoch,
        };

        final direct = GameState.fromJson(v1Json, fallbackNow: now);
        expect(direct.schemaVersion, 2);
        expect(direct.totalUpgradesBought, 10);
        expect(direct.totalCoinsForPrestige, 85000.0);
        expect(direct.instantCashAvailableAt, isNull);

        final storage = MemoryStorageService();
        await storage.writeString(StorageKeys.gameSave, jsonEncode(v1Json));
        final loaded = await GameSaveRepository(storage).load(fallbackNow: now);
        expect(loaded, equals(direct));
      },
    );
  });
}
