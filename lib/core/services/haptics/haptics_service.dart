/// Abstraction over tactile feedback.
abstract interface class HapticsService {
  Future<void> lightImpact();
  Future<void> mediumImpact();
}
