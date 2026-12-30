import 'package:chai_tycoon/core/constants/storage_keys.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/auth/fake_auth_repository.dart';
import 'package:chai_tycoon/core/services/notifications/notification_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/features/settings/data/settings_repository.dart';
import 'package:chai_tycoon/features/settings/domain/settings_state.dart';
import 'package:chai_tycoon/features/settings/presentation/settings_controller.dart';
import 'package:chai_tycoon/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _SpyNotificationService implements NotificationService {
  int initCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> cancelAll() async {
    cancelCalls += 1;
  }

  @override
  Future<void> initialize() async {
    initCalls += 1;
  }

  @override
  Future<void> scheduleOfflineCapReminder(Duration delay) async {}
}

void main() {
  group('SettingsState & SettingsRepository', () {
    test('serializes and restores preference values', () {
      const state = SettingsState(
        soundEnabled: false,
        hapticsEnabled: true,
        notificationsEnabled: false,
      );

      final decoded = SettingsState.fromJson(state.toJson());
      expect(decoded.soundEnabled, isFalse);
      expect(decoded.hapticsEnabled, isTrue);
      expect(decoded.notificationsEnabled, isFalse);
    });

    test('falls back to defaults on invalid or corrupt storage', () async {
      final storage = MemoryStorageService();
      await storage.writeString(StorageKeys.settings, '{not-valid-json');

      final loaded = await SettingsRepository(storage).load();
      expect(loaded.soundEnabled, isTrue);
      expect(loaded.hapticsEnabled, isTrue);
      expect(loaded.notificationsEnabled, isTrue);
    });

    test('persists changes and handles notification toggles', () async {
      final storage = MemoryStorageService();
      final notifications = _SpyNotificationService();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          notificationServiceProvider.overrideWithValue(notifications),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(settingsControllerProvider.notifier);
      await controller.setSoundEnabled(false);
      await controller.setHapticsEnabled(false);
      await controller.setNotificationsEnabled(false);

      expect(notifications.cancelCalls, 1);

      final reloaded = await SettingsRepository(storage).load();
      expect(reloaded.soundEnabled, isFalse);
      expect(reloaded.hapticsEnabled, isFalse);
      expect(reloaded.notificationsEnabled, isFalse);

      await controller.setNotificationsEnabled(true);
      expect(notifications.initCalls, 1);
    });
  });

  group('SettingsDialog', () {
    testWidgets('toggles preferences and displays signed-out state', (
      tester,
    ) async {
      final storage = MemoryStorageService();
      final auth = FakeAuthRepository();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Center(child: SettingsDialog()),
              ),
            ),
          ),
        ),
      );

      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('Sound Effects'), findsOneWidget);
      expect(find.text('Haptics'), findsOneWidget);
      expect(find.text('Offline Reminders'), findsOneWidget);
      expect(find.text('LOCAL ONLY'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Discord'), findsOneWidget);

      await tester.tap(find.text('Offline Reminders'));
      await tester.pumpAndSettle();

      final saved = await SettingsRepository(storage).load();
      expect(saved.notificationsEnabled, isFalse);
    });

    testWidgets('shows signed-in account controls and linked providers', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      addTearDown(auth.dispose);
      await auth.signInWithGoogle();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Center(child: SettingsDialog()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Google · Linked'), findsOneWidget);
      expect(find.text('Link Discord'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);
    });
  });
}
