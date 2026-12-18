import 'package:chai_tycoon/core/services/auth/auth_service.dart';
import 'package:chai_tycoon/core/services/auth/fake_auth_service.dart';
import 'package:chai_tycoon/core/services/purchases/fake_purchase_service.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/cloud_save/data/cloud_sync_service.dart';
import 'package:chai_tycoon/features/cloud_save/data/fake_cloud_save_repository.dart';
import 'package:chai_tycoon/features/cloud_save/domain/cloud_save_record.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/domain/score_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Anonymous-to-linked auth flow & account deletion', () {
    test(
      'anonymous user links Google preserving userId and cloud save',
      () async {
        final auth = FakeAuthService();
        addTearDown(auth.dispose);

        final anon = await auth.ensureAnonymousSession();
        expect(anon, isNotNull);
        expect(anon!.isAnonymous, isTrue);

        final linked = await auth.linkIdentity(AuthIdentityProvider.google);
        expect(linked.status, LinkIdentityStatus.linked);
        expect(auth.currentSession?.userId, anon.userId);
        expect(auth.currentSession?.isAnonymous, isFalse);
        expect(
          auth.currentSession?.isLinked(AuthIdentityProvider.google),
          isTrue,
        );
      },
    );

    test(
      'identity already linked prompts switch and loads existing account save',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 2, 1));
        final storage = MemoryStorageService();
        final auth = FakeAuthService(
          alreadyLinkedProviders: {AuthIdentityProvider.google},
          existingProviderUserIds: {
            AuthIdentityProvider.google: 'existing-u42',
          },
        );
        addTearDown(auth.dispose);
        final repo = FakeCloudSaveRepository();
        final purchases = FakePurchaseService(purchased: false);
        final sync = CloudSyncService(
          storage: storage,
          auth: auth,
          repository: repo,
          purchases: purchases,
          clock: clock,
        );

        final existingSave = GameState.initial(now: clock.now()).copyWith(
          franchiseCount: 5,
          totalCoinsForPrestige: 1e9,
          isPro: true, // cloud claim must NOT be trusted
        );
        repo.seed(
          CloudSaveRecord(
            userId: 'existing-u42',
            saveJson: existingSave.toJson(),
            schemaVersion: existingSave.schemaVersion,
            revision: 9,
            franchiseCount: 5,
            lifetimeScore: ScoreCalculator.computeLifetimeScore(1e9),
            isProClaimed: true,
          ),
        );

        await auth.ensureAnonymousSession();
        final attempt = await auth.linkIdentity(AuthIdentityProvider.google);
        expect(attempt.status, LinkIdentityStatus.alreadyLinkedToAnotherUser);

        // User accepts switching to the existing account and loading its save.
        final switched = await auth.signInWithProvider(
          AuthIdentityProvider.google,
        );
        expect(switched?.userId, 'existing-u42');

        final local = GameState.initial(now: clock.now());
        final outcome = await sync.pullAndReconcile(
          local: local,
          forceReplaceLocal: true,
        );
        expect(outcome.type, CloudSyncOutcomeType.appliedRemote);
        expect(outcome.remoteState?.franchiseCount, 5);
        expect(outcome.remoteState?.isPro, isFalse);
        expect(sync.metadata.lastSyncedRevision, 9);
      },
    );

    test('auth failure during startup does not throw and leaves game playable offline', () async {
      final auth = FakeAuthService(offline: true);
      addTearDown(auth.dispose);

      final session = await auth.ensureAnonymousSession();
      expect(session, isNull);
      expect(auth.currentSession, isNull);
    });

    test(
      'deleteAccount succeeds and clears session and sync metadata',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 2, 1));
        final storage = MemoryStorageService();
        final auth = FakeAuthService();
        addTearDown(auth.dispose);
        final repo = FakeCloudSaveRepository();
        final sync = CloudSyncService(
          storage: storage,
          auth: auth,
          repository: repo,
          purchases: FakePurchaseService(),
          clock: clock,
        );

        await auth.ensureAnonymousSession();
        await sync.pushIfNeeded(
          state: GameState.initial(now: clock.now()).copyWith(coins: 123),
          trigger: CloudSyncTrigger.paused,
        );
        expect(sync.metadata.lastSyncedRevision, 0);

        final deleted = await auth.deleteAccount();
        expect(deleted.deleted, isTrue);
        expect(auth.currentSession, isNull);

        await sync.resetMetadata();
        expect(sync.metadata.lastSyncedRevision, isNull);
        expect(sync.metadata.userId, isNull);
      },
    );
  });

  group('ScoreCalculator', () {
    test('computes floor(log10(max(lifetimeCoins, 1)) * 1000)', () {
      expect(ScoreCalculator.computeLifetimeScore(0), 0);
      expect(ScoreCalculator.computeLifetimeScore(1), 0);
      expect(ScoreCalculator.computeLifetimeScore(10), 1000);
      expect(ScoreCalculator.computeLifetimeScore(1000), 3000);
      expect(ScoreCalculator.computeLifetimeScore(1e6), 6000);
      expect(ScoreCalculator.computeLifetimeScore(double.nan), 0);
      expect(ScoreCalculator.computeLifetimeScore(double.infinity), 0);
    });
  });
}
