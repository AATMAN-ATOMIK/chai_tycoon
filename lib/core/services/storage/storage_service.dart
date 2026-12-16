/// Abstract key-value persistence layer.
abstract interface class StorageService {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<void> remove(String key);
}
