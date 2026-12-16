import 'haptics_service.dart';

/// No-op [HapticsService] spy for tests.
final class FakeHapticsService implements HapticsService {
  int lightCalls = 0;
  int mediumCalls = 0;

  @override
  Future<void> lightImpact() async {
    lightCalls++;
  }

  @override
  Future<void> mediumImpact() async {
    mediumCalls++;
  }
}
