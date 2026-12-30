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
import 'package:chai_tycoon/features/game/domain/score_calculator.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/leaderboard/data/fake_leaderboard_repository.dart';
import 'package:chai_tycoon/features/leaderboard/domain/leaderboard_models.dart';
import 'package:chai_tycoon/features/leaderboard/presentation/leaderboard_providers.dart';
import 'package:chai_tycoon/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('OAuth sign-in, linking, first sign-in sync & sign-out', () {
    test(
      'signed-out offline play never pushes cloud or submits scores',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 27));
        final storage = MemoryStorageService();
        final auth = FakeAuthRepository();
        addTearDown(auth.dispose);
        final cloudRepo = FakeCloudSaveRepository();
        final leaderboardRepo = FakeLeaderboardRepository(clock: clock);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(storage),
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            cloudSaveRepositoryProvider.overrideWithValue(cloudRepo),
            leaderboardRepositoryProvider.overrideWithValue(leaderboardRepo),
            initialGameStateProvider.overrideWithValue(
              GameState.initial(now: clock.now()).copyWith(coins: 100),
            ),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(gameControllerProvider.notifier);
        controller.tap();
        controller.handleAppBackgrounded(syncCloud: true);
        final submit = await controller.submitScoreNow();
        await Future<void>.delayed(const Duration(milliseconds: 10));

        expect(cloudRepo.pushCalls, 0);
        expect(leaderboardRepo.submitCalls, 0);
        expect(submit.status, ScoreSubmitStatus.unauthorized);
        expect(container.read(gameControllerProvider).totalTaps, 1);
      },
    );

    test(
      'first sign-in uploads local save when no cloud save exists',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 27));
        final storage = MemoryStorageService();
        final auth = FakeAuthRepository();
        addTearDown(auth.dispose);
        final cloudRepo = FakeCloudSaveRepository();

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(storage),
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            cloudSaveRepositoryProvider.overrideWithValue(cloudRepo),
            initialGameStateProvider.overrideWithValue(
              GameState.initial(
                now: clock.now(),
              ).copyWith(coins: 500, totalTaps: 42, totalCoinsForPrestige: 500),
            ),
          ],
        );
        addTearDown(container.dispose);

        final signIn = await auth.signInWithGoogle();
        expect(signIn.status, SignInStatus.signedIn);

        final controller = container.read(gameControllerProvider.notifier);
        final outcome = await controller.handlePostSignIn();
        expect(outcome.type, CloudSyncOutcomeType.pushed);
        expect(cloudRepo.peek(signIn.user!.userId)?.revision, 0);
        expect(cloudRepo.peek(signIn.user!.userId)?.saveJson['totalTaps'], 42);
      },
    );

    test(
      'first sign-in runs conflict resolution: higher wins, diverged prompts',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 27));
        final storage = MemoryStorageService();
        final auth = FakeAuthRepository(
          providerUserIds: {AuthIdentityProvider.discord: 'discord-u1'},
        );
        addTearDown(auth.dispose);
        final cloudRepo = FakeCloudSaveRepository();
        final purchases = FakePurchaseService(purchased: false);

        // Case A: Cloud save clearly higher -> applied automatically (never trusting isPro).
        final cloudHigher = GameState.initial(
          now: clock.now(),
        ).copyWith(franchiseCount: 4, totalCoinsForPrestige: 1e9, isPro: true);
        cloudRepo.seed(
          CloudSaveRecord(
            userId: 'discord-u1',
            saveJson: cloudHigher.toJson(),
            schemaVersion: cloudHigher.schemaVersion,
            revision: 3,
            franchiseCount: 4,
            lifetimeScore: ScoreCalculator.computeLifetimeScore(1e9),
            isProClaimed: true,
          ),
        );

        final sync = CloudSyncService(
          storage: storage,
          auth: auth,
          repository: cloudRepo,
          purchases: purchases,
          clock: clock,
        );
        await auth.signInWithDiscord();
        final localLower = GameState.initial(now: clock.now())
            .copyWith(franchiseCount: 1, totalCoinsForPrestige: 10000);
        final autoOutcome = await sync.pullAndReconcile(
          local: localLower,
          uploadIfMissing: true,
        );
        expect(autoOutcome.type, CloudSyncOutcomeType.appliedRemote);
        expect(autoOutcome.remoteState?.franchiseCount, 4);
        expect(autoOutcome.remoteState?.isPro, isFalse);

        // Case B: Diverged saves -> prompts user choice, never overwrites silently.
        final localDiverged = GameState.initial(now: clock.now()).copyWith(
          franchiseCount: 4,
          totalCoinsForPrestige: 1e9,
          claimedAchievementIds: {'first_pour'},
        );
        final cloudDiverged = localDiverged.copyWith(
          claimedAchievementIds: {'gear_up'},
        );
        cloudRepo.seed(
          CloudSaveRecord(
            userId: 'discord-u1',
            saveJson: cloudDiverged.toJson(),
            schemaVersion: cloudDiverged.schemaVersion,
            revision: 4,
            franchiseCount: 4,
            lifetimeScore: ScoreCalculator.computeLifetimeScore(1e9),
            isProClaimed: false,
          ),
        );
        final choiceOutcome = await sync.pullAndReconcile(
          local: localDiverged,
          uploadIfMissing: true,
        );
        expect(choiceOutcome.type, CloudSyncOutcomeType.needsUserChoice);
        expect(choiceOutcome.conflict, isNotNull);
      },
    );

    test('manual identity linking connects Google <-> Discord and handles already-linked', () async {
      final auth = FakeAuthRepository(
        alreadyLinkedProviders: {AuthIdentityProvider.discord},
        providerUserIds: {AuthIdentityProvider.discord: 'existing-d99'},
      );
      addTearDown(auth.dispose);

      // Google user tries to link Discord which is already bound to another user.
      final signedIn = await auth.signInWithGoogle();
      expect(signedIn.user?.isLinked(AuthIdentityProvider.google), isTrue);

      final attempt = await auth.linkIdentity(AuthIdentityProvider.discord);
      expect(attempt.status, LinkIdentityStatus.alreadyLinkedToAnotherUser);

      final switched = await auth.switchAccount(AuthIdentityProvider.discord);
      expect(switched?.userId, 'existing-d99');

      // Fresh Discord account links Google cleanly keeping same userId.
      auth.alreadyLinkedProviders.clear();
      final googleLink = await auth.linkIdentity(AuthIdentityProvider.google);
      expect(googleLink.status, LinkIdentityStatus.linked);
      expect(auth.currentUser?.userId, 'existing-d99');
      expect(auth.currentUser?.isLinked(AuthIdentityProvider.google), isTrue);
      expect(auth.currentUser?.isLinked(AuthIdentityProvider.discord), isTrue);
    });

    test(
      'sign-out stops sync, clears metadata, and keeps local save intact',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 27));
        final storage = MemoryStorageService();
        final auth = FakeAuthRepository();
        addTearDown(auth.dispose);
        final cloudRepo = FakeCloudSaveRepository();

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(storage),
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            cloudSaveRepositoryProvider.overrideWithValue(cloudRepo),
            initialGameStateProvider.overrideWithValue(
              GameState.initial(now: clock.now()).copyWith(coins: 777),
            ),
          ],
        );
        addTearDown(container.dispose);

        await auth.signInWithGoogle();
        final controller = container.read(gameControllerProvider.notifier);
        await controller.handlePostSignIn();
        expect(cloudRepo.pushCalls, 1);

        await controller.handleSignOut();
        expect(auth.currentUser, isNull);
        expect(container.read(gameControllerProvider).coins, 777);
        expect(
          container.read(cloudSyncServiceProvider).metadata.lastSyncedRevision,
          isNull,
        );

        // Subsequent paused save does NOT push while signed out.
        controller.tap();
        controller.handleAppBackgrounded(syncCloud: true);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(cloudRepo.pushCalls, 1);
      },
    );

    test(
      'deleteAccount deletes account and leaves signed-out local save intact',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 27));
        final storage = MemoryStorageService();
        final auth = FakeAuthRepository();
        addTearDown(auth.dispose);
        final cloudRepo = FakeCloudSaveRepository();
        final sync = CloudSyncService(
          storage: storage,
          auth: auth,
          repository: cloudRepo,
          purchases: FakePurchaseService(),
          clock: clock,
        );

        await auth.signInWithGoogle();
        await sync.pushIfNeeded(
          state: GameState.initial(now: clock.now()).copyWith(coins: 123),
          trigger: CloudSyncTrigger.paused,
        );
        expect(sync.metadata.lastSyncedRevision, 0);

        final deleted = await auth.deleteAccount();
        expect(deleted.deleted, isTrue);
        expect(auth.currentUser, isNull);

        await sync.resetMetadata();
        expect(sync.metadata.lastSyncedRevision, isNull);
        expect(sync.metadata.userId, isNull);
      },
    );

    testWidgets('Settings shows redesigned sign-in actions when signed out', (
      tester,
    ) async {
      final auth = FakeAuthRepository();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supabaseConfiguredProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showSettingsDialog(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('SETTINGS'), findsOneWidget);
      expect(find.text('LOCAL ONLY'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Discord'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(find.text('Google · Linked'), findsOneWidget);
      expect(find.text('Link Discord'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
    });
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
