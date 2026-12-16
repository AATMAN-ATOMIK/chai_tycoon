import 'audio_service.dart';

/// No-op [AudioService] spy for tests and silent environments.
final class FakeAudioService implements AudioService {
  int tapCalls = 0;
  int upgradeCalls = 0;
  int coinCalls = 0;

  @override
  Future<void> playTap() async {
    tapCalls++;
  }

  @override
  Future<void> playUpgrade() async {
    upgradeCalls++;
  }

  @override
  Future<void> playCoin() async {
    coinCalls++;
  }

  @override
  Future<void> dispose() async {}
}
