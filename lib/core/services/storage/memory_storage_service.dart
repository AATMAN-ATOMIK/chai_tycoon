import 'storage_service.dart';

/// In-memory [StorageService] for unit and controller tests.
final class MemoryStorageService implements StorageService {
  final Map<String, String> _store = <String, String>{};

  Map<String, String> get snapshot => Map<String, String>.unmodifiable(_store);

  @override
  Future<String?> readString(String key) async => _store[key];

  @override
  Future<void> writeString(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }
}
