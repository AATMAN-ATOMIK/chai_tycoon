import 'notification_service.dart';

/// No-op [NotificationService] spy for tests.
final class FakeNotificationService implements NotificationService {
  bool initialized = false;
  final List<Duration> scheduledDelays = [];
  int cancelCalls = 0;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> scheduleOfflineCapReminder(Duration delay) async {
    scheduledDelays.add(delay);
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
  }
}
