import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/services/auth/auth_service.dart';
import '../data/cloud_save_repository.dart';
import '../data/cloud_sync_service.dart';
import '../data/fake_cloud_save_repository.dart';

/// Overridden in `bootstrap.dart` with [SupabaseCloudSaveRepository] when configured.
final cloudSaveRepositoryProvider = Provider<CloudSaveRepository>(
  (ref) => FakeCloudSaveRepository(),
);

/// Orchestrates dirty checks, optimistic-concurrency pushes, offline queueing,
/// exponential backoff, and conflict resolution.
final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return CloudSyncService(
    storage: ref.watch(storageServiceProvider),
    auth: ref.watch(authServiceProvider),
    repository: ref.watch(cloudSaveRepositoryProvider),
    purchases: ref.watch(purchaseServiceProvider),
    clock: ref.watch(clockProvider),
    isConfigured: ref.watch(supabaseConfiguredProvider),
  );
});

/// Snapshot of the current cloud sync indicator shown in Settings.
final class CloudSyncStatusSnapshot {
  const CloudSyncStatusSnapshot({
    required this.state,
    this.message,
    this.lastSyncedAt,
  });

  final CloudSyncState state;
  final String? message;
  final DateTime? lastSyncedAt;
}

final cloudSyncStatusProvider =
    NotifierProvider<CloudSyncStatusNotifier, CloudSyncStatusSnapshot>(
      CloudSyncStatusNotifier.new,
    );

final class CloudSyncStatusNotifier extends Notifier<CloudSyncStatusSnapshot> {
  @override
  CloudSyncStatusSnapshot build() {
    final configured = ref.watch(supabaseConfiguredProvider);
    return CloudSyncStatusSnapshot(
      state: configured ? CloudSyncState.idle : CloudSyncState.notConfigured,
    );
  }

  void update(CloudSyncService service) {
    state = CloudSyncStatusSnapshot(
      state: service.status,
      message: service.lastError,
      lastSyncedAt: service.metadata.lastSuccessfulSyncAt,
    );
  }
}

/// Holds a pending save conflict that requires an explicit player choice.
final pendingSaveConflictProvider =
    NotifierProvider<PendingSaveConflictNotifier, PendingSaveConflict?>(
      PendingSaveConflictNotifier.new,
    );

final class PendingSaveConflictNotifier
    extends Notifier<PendingSaveConflict?> {
  @override
  PendingSaveConflict? build() => null;

  void present(PendingSaveConflict conflict) {
    state = conflict;
  }

  void clear() {
    state = null;
  }
}

/// Reactive stream of auth session changes seeded with the current session.
final authSessionProvider = StreamProvider<AuthSessionInfo?>((ref) async* {
  final auth = ref.watch(authServiceProvider);
  yield auth.currentSession;
  yield* auth.onSessionChanged;
});
