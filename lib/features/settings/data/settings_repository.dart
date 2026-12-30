import 'dart:convert';

import '../../../core/constants/storage_keys.dart';
import '../../../core/services/storage/storage_service.dart';
import '../domain/settings_state.dart';

/// Persists and restores [SettingsState] as JSON via [StorageService].
final class SettingsRepository {
  const SettingsRepository(this._storage);

  final StorageService _storage;

  Future<SettingsState> load() async {
    final raw = await _storage.readString(StorageKeys.settings);
    if (raw == null || raw.isEmpty) return const SettingsState();

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const SettingsState();
      return SettingsState.fromJson(decoded);
    } on FormatException {
      return const SettingsState();
    } on TypeError {
      return const SettingsState();
    }
  }

  Future<void> save(SettingsState state) async {
    await _storage.writeString(
      StorageKeys.settings,
      jsonEncode(state.toJson()),
    );
  }
}
