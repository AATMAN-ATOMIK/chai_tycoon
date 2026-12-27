import 'package:chai_tycoon/core/services/auth/auth_repository.dart';
import 'package:chai_tycoon/core/services/auth/fake_auth_repository.dart';
import 'package:chai_tycoon/core/constants/supabase_config.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/leaderboard/data/fake_leaderboard_repository.dart';
import 'package:chai_tycoon/features/leaderboard/domain/leaderboard_models.dart';
import 'package:chai_tycoon/features/leaderboard/presentation/leaderboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeLeaderboardRepository', () {
    late FakeClock clock;
    late FakeLeaderboardRepository repo;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 12, 27, 12, 0));
      repo = FakeLeaderboardRepository(clock: clock, currentUserId: 'u-me');
    });

    test('ranks entries with ties using window-rank semantics', () async {
      repo.seedScore(
        seasonId: SeasonInfo.allTimeId,
        userId: 'u-1',
        displayName: 'Alpha',
        score: 9000,
        franchiseCount: 2,
        updatedAt: DateTime.utc(2026, 12, 27, 10, 0),
      );
      repo.seedScore(
        seasonId: SeasonInfo.allTimeId,
        userId: 'u-2',
        displayName: 'Beta',
        score: 9000,
        franchiseCount: 2,
        updatedAt: DateTime.utc(2026, 12, 27, 11, 0),
      );
      repo.seedScore(
        seasonId: SeasonInfo.allTimeId,
        userId: 'u-me',
        displayName: 'Gamma',
        score: 7000,
        franchiseCount: 1,
        updatedAt: DateTime.utc(2026, 12, 27, 11, 30),
      );

      final page = await repo.fetchLeaderboard(seasonId: SeasonInfo.allTimeId);
      expect(page.entries.map((e) => e.rank).toList(), [1, 1, 3]);
      expect(page.entries.last.isMe, isTrue);

      final myRank = await repo.fetchMyRank(seasonId: SeasonInfo.allTimeId);
      expect(myRank?.rank, 3);
      expect(myRank?.lifetimeScore, 7000);
    });

    test(
      'enforces rate limit, plausibility checks, and non-decreasing scores',
      () async {
        // Initial submission exceeding grace is rejected and logged as anomaly.
        final huge = await repo.submitScore(
          score: 20000,
          franchiseCount: 0,
          clientTimestamp: clock.now(),
        );
        expect(huge.status, ScoreSubmitStatus.rejectedAnomaly);
        expect(repo.anomalyLog, contains('initial_score_exceeds_grace'));

        // Valid initial submission accepted.
        final ok = await repo.submitScore(
          score: 3000,
          franchiseCount: 0,
          clientTimestamp: clock.now(),
        );
        expect(ok.status, ScoreSubmitStatus.accepted);

        // Immediate re-submit is rate limited.
        clock.advance(const Duration(seconds: 20));
        final limited = await repo.submitScore(
          score: 3100,
          franchiseCount: 0,
          clientTimestamp: clock.now(),
        );
        expect(limited.status, ScoreSubmitStatus.rateLimited);

        // Lower score after cooldown never decreases stored score.
        clock.advance(const Duration(seconds: 60));
        final lower = await repo.submitScore(
          score: 1000,
          franchiseCount: 0,
          clientTimestamp: clock.now(),
        );
        expect(lower.status, ScoreSubmitStatus.accepted);
        final rank = await repo.fetchMyRank(seasonId: SeasonInfo.allTimeId);
        expect(rank?.lifetimeScore, 3000);

        // Implausible jump after 1 minute is rejected and logged.
        clock.advance(const Duration(seconds: 60));
        final cheat = await repo.submitScore(
          score: 100000,
          franchiseCount: 10,
          clientTimestamp: clock.now(),
        );
        expect(cheat.status, ScoreSubmitStatus.rejectedAnomaly);
        expect(repo.anomalyLog, contains('score_increase_exceeds_limit'));
      },
    );

    test(
      'applies display name length, profanity, and uniqueness handling',
      () async {
        final tooShort = await repo.setDisplayName('ab');
        expect(tooShort.success, isFalse);

        final profane = await repo.setDisplayName('bad shit name');
        expect(profane.success, isFalse);

        repo.seedScore(
          seasonId: SeasonInfo.allTimeId,
          userId: 'other',
          displayName: 'MumbaiKing',
          score: 5000,
          franchiseCount: 1,
          updatedAt: clock.now(),
        );
        final unique = await repo.setDisplayName('MumbaiKing');
        expect(unique.success, isTrue);
        expect(unique.displayName, isNot('MumbaiKing'));
        expect(unique.displayName, contains('#'));
      },
    );

    test(
      'offline fetch falls back to cached entries or offline empty state',
      () async {
        repo.offline = true;
        final emptyOffline = await repo.fetchLeaderboard(
          seasonId: SeasonInfo.allTimeId,
        );
        expect(emptyOffline.isEmptyOffline, isTrue);

        repo.offline = false;
        await repo.submitScore(
          score: 3000,
          franchiseCount: 0,
          clientTimestamp: clock.now(),
        );
        final live = await repo.fetchLeaderboard(
          seasonId: SeasonInfo.allTimeId,
        );
        expect(live.entries, hasLength(1));

        repo.offline = true;
        final cached = await repo.fetchLeaderboard(
          seasonId: SeasonInfo.allTimeId,
        );
        expect(cached.fromCache, isTrue);
        expect(cached.isOffline, isTrue);
        expect(cached.entries, hasLength(1));
      },
    );
  });

  group('LeaderboardSubmitCoordinator & providers', () {
    test('throttles normal submissions, skips duplicates, and backs off on offline', () async {
      final clock = FakeClock(DateTime.utc(2026, 12, 27, 12, 0));
      final repo = FakeLeaderboardRepository(clock: clock);
      final coordinator = LeaderboardSubmitCoordinator(
        repository: repo,
        clock: clock,
      );

      final s1 = GameState.initial(now: clock.now())
          .copyWith(totalCoinsEarnedAllTime: 1000);
      final first = await coordinator.submitIfEligible(s1);
      expect(first.status, ScoreSubmitStatus.accepted);
      expect(repo.submitCalls, 1);

      // Changed score within 3 minutes of last attempt is throttled.
      clock.advance(const Duration(minutes: 2));
      final s2 = s1.copyWith(totalCoinsEarnedAllTime: 10000);
      final early = await coordinator.submitIfEligible(s2);
      expect(early.status, ScoreSubmitStatus.skipped);

      // Duplicate unchanged score skipped even after throttle interval.
      clock.advance(SupabaseConfig.leaderboardSubmitInterval);
      final dup = await coordinator.submitIfEligible(s1);
      expect(dup.status, ScoreSubmitStatus.skipped);
      expect(repo.submitCalls, 1);

      // Offline failure triggers backoff after throttle interval passes.
      repo.offline = true;
      final off = await coordinator.submitIfEligible(s2);
      expect(off.status, ScoreSubmitStatus.offline);
      expect(coordinator.consecutiveFailures, 1);

      // Immediately retrying respects backoff window.
      final backedOff = await coordinator.submitIfEligible(
        s2,
        isFranchiseEvent: true,
      );
      expect(backedOff.status, ScoreSubmitStatus.rateLimited);
    });

    test('GameController submits score right after performFranchise when signed in', () async {
      final clock = FakeClock(DateTime.utc(2026, 12, 27, 12, 0));
      final auth = FakeAuthRepository(
        initialUser: const AuthUser(
          userId: 'user-1',
          linkedProviders: {AuthIdentityProvider.google},
        ),
      );
      addTearDown(auth.dispose);
      final repo = FakeLeaderboardRepository(clock: clock);
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(MemoryStorageService()),
          supabaseConfiguredProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(auth),
          leaderboardRepositoryProvider.overrideWithValue(repo),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: clock.now()).copyWith(
              totalCoinsForPrestige: 1e7,
              totalCoinsEarnedAllTime: 1e7,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      final franchised = controller.performFranchise();
      expect(franchised, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(repo.submitCalls, 1);
    });
  });
}
