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

      final original = GameState(
        schemaVersion: GameState.currentSchemaVersion,
        coins: 12345.5,
        totalTaps: 420,
        totalCoinsThisRun: 90000,
        totalCoinsEarnedAllTime: 2500000,
        upgradeLevels: const {
          UpgradeCatalog.betterStoveId: 5,
          UpgradeCatalog.neonSignId: 2,
        },
        unspentFranchisePoints: 3,
        spentFranchisePoints: 2,
        franchisePerkLevels: const {FranchisePerkCatalog.goldenKettleId: 1},
        franchiseCount: 1,
        highestStallIndex: 1,
        isPro: true,
        boostExpiresAt: boostExpires,
        claimedAchievementIds: const {'first_pour', 'first_thousand'},
        lastSavedAt: savedAt,
      );

      final roundTripped = GameState.fromJson(
        original.toJson(),
        fallbackNow: DateTime.utc(2026, 1, 1),
      );

      expect(roundTripped, equals(original));
    });

    test('GameSaveRepository saves and loads via MemoryStorageService', () async {
      final storage = MemoryStorageService();
      final repo = GameSaveRepository(storage);
      final now = DateTime.utc(2026, 6, 1, 10, 0);

      final state = GameState.initial(now: now).copyWith(
        coins: 777,
        totalTaps: 12,
        isPro: true,
      );

      await repo.save(state);
      final loaded = await repo.load(fallbackNow: now);

      expect(loaded, equals(state));
    });

    test('GameSaveRepository returns null on corrupted JSON', () async {
      final storage = MemoryStorageService();
      await storage.writeString(StorageKeys.gameSave, '{not-valid-json');
      final repo = GameSaveRepository(storage);

      final loaded = await repo.load(fallbackNow: DateTime.utc(2026, 1, 1));
      expect(loaded, isNull);
    });

    test('SaveMigration stamps current schemaVersion on legacy payloads', () {
      final migrated = SaveMigration.migrate({'coins': 100});
      expect(migrated['schemaVersion'], GameState.currentSchemaVersion);
    });
  });
}
