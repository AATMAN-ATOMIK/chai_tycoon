/// Abstraction over sound effects playback.
abstract interface class AudioService {
  Future<void> playTap();
  Future<void> playUpgrade();
  Future<void> playCoin();
  Future<void> dispose();
}
