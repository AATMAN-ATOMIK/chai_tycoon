import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/supabase_config.dart';
import '../../../core/providers/clock_provider.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/services/auth/auth_repository.dart';
import '../../../core/utils/clock.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';
import '../../game/domain/game_state.dart';
import '../../game/domain/score_calculator.dart';
import '../data/fake_leaderboard_repository.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_models.dart';

/// Overridden in `bootstrap.dart` with [SupabaseLeaderboardRepository] when configured.
final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => FakeLeaderboardRepository(clock: ref.watch(clockProvider)),
);

/// Currently selected season ID (`all_time` by default).
final selectedSeasonIdProvider =
    NotifierProvider<SelectedSeasonIdNotifier, String>(
      SelectedSeasonIdNotifier.new,
    );

final class SelectedSeasonIdNotifier extends Notifier<String> {
  @override
  String build() => SeasonInfo.allTimeId;

  void select(String seasonId) {
    state = seasonId;
  }
}

/// Available leaderboard seasons (always includes `all_time`).
final leaderboardSeasonsProvider = FutureProvider<List<SeasonInfo>>((ref) {
  final configured = ref.watch(supabaseConfiguredProvider);
  final user = ref.watch(authUserProvider).value;
  if (!configured || user == null) {
    return <SeasonInfo>[
      SeasonInfo(
        id: SeasonInfo.allTimeId,
        cadence: 'all_time',
        startsAt: DateTime.utc(2026, 1, 1),
        isActive: true,
      ),
    ];
  }
  return ref.watch(leaderboardRepositoryProvider).fetchSeasons();
});

/// Cached/live leaderboard entries for the selected season.
///
/// Call `ref.read(leaderboardEntriesProvider.notifier).refresh()` for
/// pull-to-refresh. Returns an offline empty state cleanly when unreachable.
final leaderboardEntriesProvider =
    AsyncNotifierProvider<LeaderboardEntriesNotifier, LeaderboardFetchResult>(
      LeaderboardEntriesNotifier.new,
    );

final class LeaderboardEntriesNotifier
    extends AsyncNotifier<LeaderboardFetchResult> {
  @override
  Future<LeaderboardFetchResult> build() async {
    final seasonId = ref.watch(selectedSeasonIdProvider);
    final configured = ref.watch(supabaseConfiguredProvider);
    final user = ref.watch(authUserProvider).value;
    if (!configured) {
      return LeaderboardFetchResult(
        entries: const <LeaderboardEntry>[],
        seasonId: seasonId,
        isOffline: true,
        errorMessage: 'Cloud leaderboard not configured.',
      );
    }
    if (user == null) {
      return LeaderboardFetchResult(
        entries: const <LeaderboardEntry>[],
        seasonId: seasonId,
        errorMessage: 'Sign in to join the leaderboard.',
      );
    }
    return ref
        .watch(leaderboardRepositoryProvider)
        .fetchLeaderboard(seasonId: seasonId);
  }

  Future<void> refresh() async {
    final seasonId = ref.read(selectedSeasonIdProvider);
    final configured = ref.read(supabaseConfiguredProvider);
    final user = ref.read(authRepositoryProvider).currentUser;
    if (!configured || user == null) {
      state = AsyncData(
        LeaderboardFetchResult(
          entries: const <LeaderboardEntry>[],
          seasonId: seasonId,
          isOffline: !configured,
          errorMessage: configured
              ? 'Sign in to join the leaderboard.'
              : 'Cloud leaderboard not configured.',
        ),
      );
      return;
    }
    final result = await ref
        .read(leaderboardRepositoryProvider)
        .fetchLeaderboard(seasonId: seasonId, forceRefresh: true);
    if (!ref.mounted) return;
    state = AsyncData(result);
  }
}

/// Authenticated player's rank in the currently selected season.
final myRankProvider = FutureProvider<MyRankInfo?>((ref) async {
  final seasonId = ref.watch(selectedSeasonIdProvider);
  final user = ref.watch(authUserProvider).value;
  if (!ref.watch(supabaseConfiguredProvider) || user == null) return null;
  return ref
      .watch(leaderboardRepositoryProvider)
      .fetchMyRank(seasonId: seasonId);
});

/// Throttles leaderboard score submissions (at most every 3 minutes normally,
/// immediately allowed after franchise unless inside rate-limit/backoff window)
/// and tracks exponential backoff on offline/server errors.
///
/// Requires a signed-in non-anonymous user.
final class LeaderboardSubmitCoordinator {
  LeaderboardSubmitCoordinator({
    required this._repository,
    required this._clock,
    this._auth,
    this.isConfigured = true,
  });

  final LeaderboardRepository _repository;
  final Clock _clock;
  final AuthRepository? _auth;
  final bool isConfigured;

  DateTime? _lastAttemptAt;
  DateTime? _nextAllowedAt;
  int? _lastSubmittedScore;
  int? _lastSubmittedFranchise;
  int _consecutiveFailures = 0;
  bool _inFlight = false;

  int get consecutiveFailures => _consecutiveFailures;

  Future<ScoreSubmitResult> submitIfEligible(
    GameState state, {
    bool isFranchiseEvent = false,
  }) async {
    if (!isConfigured) {
      return const ScoreSubmitResult(status: ScoreSubmitStatus.skipped);
    }
    if (_auth != null && _auth.currentUser == null) {
      return const ScoreSubmitResult(status: ScoreSubmitStatus.unauthorized);
    }
    if (_inFlight) {
      return const ScoreSubmitResult(status: ScoreSubmitStatus.skipped);
    }

    final now = _clock.now();
    final score = ScoreCalculator.computeLifetimeScore(
      state.totalCoinsEarnedAllTime,
    );
    final franchiseCount = state.franchiseCount;

    // Never send duplicate unchanged scores unless it's the first submission.
    if (_lastSubmittedScore == score &&
        _lastSubmittedFranchise == franchiseCount) {
      return const ScoreSubmitResult(status: ScoreSubmitStatus.skipped);
    }

    // Respect rate-limit / backoff window.
    if (_nextAllowedAt != null && now.isBefore(_nextAllowedAt!)) {
      return ScoreSubmitResult(
        status: ScoreSubmitStatus.rateLimited,
        retryAfter: _nextAllowedAt!.difference(now),
      );
    }

    // Regular submissions are throttled to SupabaseConfig.leaderboardSubmitInterval.
    if (!isFranchiseEvent && _lastAttemptAt != null) {
      final elapsed = now.difference(_lastAttemptAt!);
      if (elapsed < SupabaseConfig.leaderboardSubmitInterval) {
        return const ScoreSubmitResult(status: ScoreSubmitStatus.skipped);
      }
    }

    _inFlight = true;
    _lastAttemptAt = now;
    try {
      final result = await _repository.submitScore(
        score: score,
        franchiseCount: franchiseCount,
        clientTimestamp: now,
      );

      switch (result.status) {
        case ScoreSubmitStatus.accepted:
          _lastSubmittedScore = score;
          _lastSubmittedFranchise = franchiseCount;
          _consecutiveFailures = 0;
          _nextAllowedAt = now.add(const Duration(seconds: 60));
        case ScoreSubmitStatus.rateLimited:
          final wait = result.retryAfter ?? const Duration(seconds: 60);
          _nextAllowedAt = now.add(wait);
        case ScoreSubmitStatus.offline:
        case ScoreSubmitStatus.error:
          _consecutiveFailures++;
          final exp = math.min(_consecutiveFailures - 1, 8);
          final delayMs = math.min(
            SupabaseConfig.initialBackoff.inMilliseconds * (1 << exp),
            SupabaseConfig.maxBackoff.inMilliseconds,
          );
          _nextAllowedAt = now.add(Duration(milliseconds: delayMs));
        case ScoreSubmitStatus.rejectedAnomaly:
        case ScoreSubmitStatus.unauthorized:
        case ScoreSubmitStatus.skipped:
          break;
      }

      return result;
    } finally {
      _inFlight = false;
    }
  }
}

final leaderboardSubmitCoordinatorProvider =
    Provider<LeaderboardSubmitCoordinator>((ref) {
      return LeaderboardSubmitCoordinator(
        repository: ref.watch(leaderboardRepositoryProvider),
        clock: ref.watch(clockProvider),
        auth: ref.watch(authRepositoryProvider),
        isConfigured: ref.watch(supabaseConfiguredProvider),
      );
    });
