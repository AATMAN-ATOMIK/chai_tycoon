import 'package:chai_tycoon/core/constants/supabase_config.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/auth/auth_repository.dart';
import 'package:chai_tycoon/core/services/auth/fake_auth_repository.dart';
import 'package:chai_tycoon/core/services/purchases/fake_purchase_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/cloud_save/data/cloud_sync_service.dart';
import 'package:chai_tycoon/features/cloud_save/data/fake_cloud_save_repository.dart';
import 'package:chai_tycoon/features/cloud_save/domain/cloud_save_record.dart';
import 'package:chai_tycoon/features/cloud_save/presentation/cloud_save_providers.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CloudSyncService', () {
    late FakeClock clock;
    late MemoryStorageService storage;
    late FakeAuthRepository auth;
    late FakeCloudSaveRepository repo;
    late FakePurchaseService purchases;
    late CloudSyncService service;

    setUp(() async {
      clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0));
      storage = MemoryStorageService();
      auth = FakeAuthRepository(
        initialUser: const AuthUser(
          userId: 'user-1',
          linkedProviders: {AuthIdentityProvider.google},
        ),
      );
      repo = FakeCloudSaveRepository();
      purchases = FakePurchaseService(purchased: false, storeAvailable: true);
      service = CloudSyncService(
        storage: storage,
        auth: auth,
        repository: repo,
        purchases: purchases,
        clock: clock,
      );
    });

    tearDown(() {
      auth.dispose();
    });

    test(
      'pushes dirty save, skips unchanged save even if lastSavedAt changes',
      () async {
        final state1 = GameState.initial(now: clock.now()).copyWith(coins: 100);
        final first = await service.pushIfNeeded(
          state: state1,
          trigger: CloudSyncTrigger.paused,
        );
        expect(first.type, CloudSyncOutcomeType.pushed);
        expect(repo.pushCalls, 1);
        expect(repo.peek('user-1')?.revision, 0);

        // Only lastSavedAt changed (like a 10s autosave bump): must skip!
        clock.advance(const Duration(seconds: 10));
        final timestampOnly = state1.copyWith(lastSavedAt: clock.now());
        final skipped = await service.pushIfNeeded(
          state: timestampOnly,
          trigger: CloudSyncTrigger.paused,
        );
        expect(skipped.type, CloudSyncOutcomeType.skipped);
        expect(repo.pushCalls, 1);

        // Real gameplay change pushes with optimistic concurrency revision = 0 -> 1.
        final state2 = timestampOnly.copyWith(coins: 250);
        final second = await service.pushIfNeeded(
          state: state2,
          trigger: CloudSyncTrigger.paused,
        );
        expect(second.type, CloudSyncOutcomeType.pushed);
        expect(repo.pushCalls, 2);
        expect(repo.pushedExpectedRevisions, [null, 0]);
        expect(repo.peek('user-1')?.revision, 1);
      },
    );

    test('periodic trigger is throttled to 5 minutes', () async {
      final state1 = GameState.initial(now: clock.now()).copyWith(coins: 50);
      final first = await service.pushIfNeeded(
        state: state1,
        trigger: CloudSyncTrigger.periodic,
      );
      expect(first.type, CloudSyncOutcomeType.pushed);
      expect(repo.pushCalls, 1);

      // Advance 2 minutes and mutate save: periodic push must still be throttled.
      clock.advance(const Duration(minutes: 2));
      final state2 = state1.copyWith(coins: 150);
      final throttled = await service.pushIfNeeded(
        state: state2,
        trigger: CloudSyncTrigger.periodic,
      );
      expect(throttled.type, CloudSyncOutcomeType.skipped);
      expect(repo.pushCalls, 1);

      // Advance past 5 minutes total: periodic push proceeds.
      clock.advance(const Duration(minutes: 4));
      final pushed = await service.pushIfNeeded(
        state: state2,
        trigger: CloudSyncTrigger.periodic,
      );
      expect(pushed.type, CloudSyncOutcomeType.pushed);
      expect(repo.pushCalls, 2);
    });

    test('offline push queues dirty flag across restart and flushes when back online', () async {
      repo.offline = true;
      final state1 = GameState.initial(now: clock.now()).copyWith(coins: 400);

      final failed = await service.pushIfNeeded(
        state: state1,
        trigger: CloudSyncTrigger.paused,
      );
      expect(failed.type, CloudSyncOutcomeType.offline);
      expect(service.metadata.hasPendingUpload, isTrue);
      expect(service.status, CloudSyncState.offline);

      // Simulate app restart with a fresh CloudSyncService reading the same storage.
      final restarted = CloudSyncService(
        storage: storage,
        auth: auth,
        repository: repo,
        purchases: purchases,
        clock: clock,
      );
      await restarted.loadMetadata();
      expect(restarted.metadata.hasPendingUpload, isTrue);

      // Still inside backoff window: does not hit network.
      repo.offline = false;
      final blocked = await restarted.pushIfNeeded(
        state: state1,
        trigger: CloudSyncTrigger.paused,
      );
      expect(blocked.type, CloudSyncOutcomeType.offline);
      expect(repo.pushCalls, 1);

      // Advance past initial backoff: queued save flushes cleanly.
      clock.advance(SupabaseConfig.initialBackoff);
      final flushed = await restarted.pushIfNeeded(
        state: state1,
        trigger: CloudSyncTrigger.paused,
      );
      expect(flushed.type, CloudSyncOutcomeType.pushed);
      expect(restarted.metadata.hasPendingUpload, isFalse);
      expect(restarted.metadata.consecutiveFailures, 0);
      expect(repo.peek('user-1'), isNotNull);
    });

    test('exponential backoff doubles delay and caps at maxBackoff', () {
      expect(CloudSyncService.computeBackoff(0), Duration.zero);
      expect(CloudSyncService.computeBackoff(1), SupabaseConfig.initialBackoff);
      expect(
        CloudSyncService.computeBackoff(2),
        SupabaseConfig.initialBackoff * 2,
      );
      expect(
        CloudSyncService.computeBackoff(3),
        SupabaseConfig.initialBackoff * 4,
      );
      expect(CloudSyncService.computeBackoff(20), SupabaseConfig.maxBackoff);
    });

    test(
      'never trusts isPro from cloud save when store says false or unavailable',
      () async {
        final remoteState = GameState.initial(now: clock.now()).copyWith(
          franchiseCount: 3,
          totalCoinsForPrestige: 1000000,
          isPro: true,
        );
        repo.seed(
          CloudSaveRecord(
            userId: 'user-1',
            saveJson: remoteState.toJson(),
            schemaVersion: remoteState.schemaVersion,
            revision: 5,
            franchiseCount: remoteState.franchiseCount,
            lifetimeScore: 6000,
            isProClaimed: true,
          ),
        );

        final local = GameState.initial(now: clock.now());

        // Case 1: store explicitly says NOT owned.
        purchases.storeAvailable = true;
        purchases.purchased = false;
        final pulled1 = await service.pullAndReconcile(local: local);
        expect(pulled1.type, CloudSyncOutcomeType.appliedRemote);
        expect(pulled1.remoteState?.franchiseCount, 3);
        expect(pulled1.remoteState?.isPro, isFalse);

        // Case 2: store unreachable / offline -> still false from cloud!
        purchases.storeAvailable = false;
        final pulled2 = await service.pullAndReconcile(
          local: local,
          forceReplaceLocal: true,
        );
        expect(pulled2.type, CloudSyncOutcomeType.appliedRemote);
        expect(pulled2.remoteState?.isPro, isFalse);

        // Case 3: store confirms owned -> true!
        purchases.storeAvailable = true;
        purchases.purchased = true;
        final pulled3 = await service.pullAndReconcile(
          local: local,
          forceReplaceLocal: true,
        );
        expect(pulled3.type, CloudSyncOutcomeType.appliedRemote);
        expect(pulled3.remoteState?.isPro, isTrue);
      },
    );

    test('optimistic concurrency conflict resolves automatically or returns choice', () async {
      final base = GameState.initial(now: clock.now())
          .copyWith(franchiseCount: 1, totalCoinsForPrestige: 10000);
      await service.pushIfNeeded(state: base, trigger: CloudSyncTrigger.paused);
      expect(repo.peek('user-1')?.revision, 0);

      // Simulate another device advancing revision to 1 with diverging achievements.
      final otherDevice = base.copyWith(claimedAchievementIds: {'gear_up'});
      repo.seed(
        CloudSaveRecord(
          userId: 'user-1',
          saveJson: otherDevice.toJson(),
          schemaVersion: otherDevice.schemaVersion,
          revision: 1,
          franchiseCount: otherDevice.franchiseCount,
          lifetimeScore: 4000,
          isProClaimed: false,
        ),
      );

      final localDiverged = base.copyWith(
        claimedAchievementIds: {'first_pour'},
      );
      final outcome = await service.pushIfNeeded(
        state: localDiverged,
        trigger: CloudSyncTrigger.paused,
      );
      expect(outcome.type, CloudSyncOutcomeType.needsUserChoice);
      expect(outcome.conflict, isNotNull);

      // Player chooses local -> overwrites remote revision 1 -> revision 2.
      final resolved = await service.resolveConflictUseLocal(
        local: localDiverged,
        conflict: outcome.conflict!,
      );
      expect(resolved.type, CloudSyncOutcomeType.pushed);
      expect(repo.peek('user-1')?.revision, 2);
    });

    test('GameController never pushes cloud on 10s autosave or inactive, pushes on pause', () async {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          supabaseConfiguredProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(auth),
          cloudSaveRepositoryProvider.overrideWithValue(repo),
          purchaseServiceProvider.overrideWithValue(purchases),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: clock.now()).copyWith(coins: 20),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      controller.tap();

      // Local autosave must NOT push to cloud.
      await controller.saveNow();
      expect(repo.pushCalls, 0);

      // Transient inactive must NOT push to cloud.
      controller.handleAppBackgrounded(syncCloud: false);
      await Future<void>.delayed(Duration.zero);
      expect(repo.pushCalls, 0);

      // Explicit paused MUST push to cloud.
      controller.handleAppBackgrounded(syncCloud: true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(repo.pushCalls, 1);
    });
  });
}
