import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/ads/ads_service.dart';
import '../services/ads/fake_ads_service.dart';
import '../services/analytics/analytics_service.dart';
import '../services/analytics/fake_analytics_service.dart';
import '../services/audio/audio_service.dart';
import '../services/audio/fake_audio_service.dart';
import '../services/auth/auth_repository.dart';
import '../services/auth/fake_auth_repository.dart';
import '../services/haptics/fake_haptics_service.dart';
import '../services/haptics/haptics_service.dart';
import '../services/notifications/fake_notification_service.dart';
import '../services/notifications/notification_service.dart';
import '../services/purchases/fake_purchase_service.dart';
import '../services/purchases/purchase_service.dart';
import '../services/storage/memory_storage_service.dart';
import '../services/storage/storage_service.dart';

/// Overridden in `bootstrap.dart` with [PrefsStorageService] for persistence.
final storageServiceProvider = Provider<StorageService>(
  (ref) => MemoryStorageService(),
);

final adsServiceProvider = Provider<AdsService>((ref) {
  final service = FakeAdsService();
  ref.onDispose(service.dispose);
  return service;
});

final purchaseServiceProvider = Provider<PurchaseService>((ref) {
  final service = FakePurchaseService();
  ref.onDispose(service.dispose);
  return service;
});

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = FakeAudioService();
  ref.onDispose(service.dispose);
  return service;
});

final hapticsServiceProvider = Provider<HapticsService>(
  (ref) => FakeHapticsService(),
);

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => FakeAnalyticsService(),
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => FakeNotificationService(),
);

/// Whether Supabase was configured via `--dart-define` and initialized cleanly.
final supabaseConfiguredProvider = Provider<bool>((ref) => false);

/// Overridden in `bootstrap.dart` with [SupabaseAuthRepository] when configured.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repo = FakeAuthRepository(enabled: false);
  ref.onDispose(repo.dispose);
  return repo;
});
