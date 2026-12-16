import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'notification_service.dart';

/// Stubbed [NotificationService] wrapping `flutter_local_notifications`.
final class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize() async {
    // Initialization settings wired during Android/iOS notification setup.
  }

  @override
  Future<void> scheduleOfflineCapReminder(Duration delay) async {
    // Scheduled reminder wired when timezone & channels are configured.
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}
