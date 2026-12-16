/// Abstraction over local reminder notifications.
abstract interface class NotificationService {
  Future<void> initialize();
  Future<void> scheduleOfflineCapReminder(Duration delay);
  Future<void> cancelAll();
}
