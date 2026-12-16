import 'package:shared_preferences/shared_preferences.dart';

import 'storage_service.dart';

/// [StorageService] backed by [SharedPreferences].
final class PrefsStorageService implements StorageService {
  PrefsStorageService(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> readString(String key) async => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}
