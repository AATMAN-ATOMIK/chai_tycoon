import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/service_providers.dart';
import '../data/settings_repository.dart';
import '../domain/settings_state.dart';

/// Overridden in `bootstrap.dart` with the persisted [SettingsState].
final initialSettingsProvider = Provider<SettingsState>(
  (ref) => const SettingsState(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(storageServiceProvider)),
);

final settingsControllerProvider =
    NotifierProvider<SettingsController, SettingsState>(SettingsController.new);

/// Sole mutator of [SettingsState]; persists updates to local storage.
final class SettingsController extends Notifier<SettingsState> {
  @override
  SettingsState build() => ref.watch(initialSettingsProvider);

  Future<void> setSoundEnabled(bool enabled) async {
    if (state.soundEnabled == enabled) return;
    state = state.copyWith(soundEnabled: enabled);
    await ref.read(settingsRepositoryProvider).save(state);
    if (enabled) {
      unawaited(ref.read(audioServiceProvider).playTap());
    }
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    if (state.hapticsEnabled == enabled) return;
    state = state.copyWith(hapticsEnabled: enabled);
    await ref.read(settingsRepositoryProvider).save(state);
    if (enabled) {
      unawaited(ref.read(hapticsServiceProvider).lightImpact());
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    if (state.notificationsEnabled == enabled) return;
    state = state.copyWith(notificationsEnabled: enabled);
    await ref.read(settingsRepositoryProvider).save(state);
    final notifications = ref.read(notificationServiceProvider);
    if (enabled) {
      await notifications.initialize();
    } else {
      await notifications.cancelAll();
    }
  }
}
