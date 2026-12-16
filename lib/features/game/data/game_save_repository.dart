import 'dart:convert';

import '../../../core/constants/storage_keys.dart';
import '../../../core/services/storage/storage_service.dart';
import '../domain/game_state.dart';
import '../domain/save_migration.dart';

/// Persists and restores [GameState] as versioned JSON via [StorageService].
final class GameSaveRepository {
  const GameSaveRepository(this._storage);

  final StorageService _storage;

  Future<GameState?> load({required DateTime fallbackNow}) async {
    final raw = await _storage.readString(StorageKeys.gameSave);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final migrated = SaveMigration.migrate(decoded);
      return GameState.fromJson(migrated, fallbackNow: fallbackNow);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> save(GameState state) async {
    final encoded = jsonEncode(state.toJson());
    await _storage.writeString(StorageKeys.gameSave, encoded);
  }
}
