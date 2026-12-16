import 'analytics_service.dart';

/// In-memory [AnalyticsService] recording logged events for tests.
final class FakeAnalyticsService implements AnalyticsService {
  final List<({String name, Map<String, Object>? parameters})> events = [];

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    events.add((name: name, parameters: parameters));
  }
}
