import 'package:flutter/services.dart';

import 'haptics_service.dart';

/// [HapticsService] backed by Flutter's [HapticFeedback].
final class SystemHapticsService implements HapticsService {
  const SystemHapticsService();

  @override
  Future<void> lightImpact() => HapticFeedback.lightImpact();

  @override
  Future<void> mediumImpact() => HapticFeedback.mediumImpact();
}
