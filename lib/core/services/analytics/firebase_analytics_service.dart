import 'package:firebase_analytics/firebase_analytics.dart';

import 'analytics_service.dart';

/// Stubbed [AnalyticsService] backed by `firebase_analytics`.
///
/// Do not instantiate until Firebase is initialized with platform config.
final class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService([this._analytics]);

  final FirebaseAnalytics? _analytics;

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    final client = _analytics ?? FirebaseAnalytics.instance;
    await client.logEvent(name: name, parameters: parameters);
  }
}
