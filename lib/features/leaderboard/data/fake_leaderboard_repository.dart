import 'dart:math' as math;

import '../../../core/utils/clock.dart';
import '../../game/domain/score_calculator.dart';
import '../domain/leaderboard_models.dart';
import 'leaderboard_repository.dart';

final class _FakeScoreRow {
  _FakeScoreRow({
    required this.userId,
    required this.lifetimeScore,
    required this.franchiseCount,
    required this.updatedAt,
  });

  final String userId;
  int lifetimeScore;
  int franchiseCount;
  DateTime updatedAt;
}

/// Deterministic in-memory [LeaderboardRepository] for unit and widget tests.
final class FakeLeaderboardRepository implements LeaderboardRepository {
  FakeLeaderboardRepository({
    Clock? clock,
    this.currentUserId = 'user-1',
    this.offline = false,
    this.minSubmitInterval = const Duration(seconds: 60),
    this.maxScoreIncreasePerHour = 25000,
    this.initialScoreGrace = 12000,
    List<SeasonInfo>? seasons,
  }) : _clock = clock ?? FakeClock(),
       _seasons =
           seasons ??
           <SeasonInfo>[
             SeasonInfo(
               id: SeasonInfo.allTimeId,
               cadence: 'all_time',
               startsAt: DateTime.utc(2026, 1, 1),
               isActive: true,
             ),
             SeasonInfo(
               id: '2026-W52',
               cadence: 'weekly',
               startsAt: DateTime.utc(2026, 12, 21),
               endsAt: DateTime.utc(2026, 12, 28),
               isActive: true,
             ),
           ];

  final Clock _clock;
  String? currentUserId;
  bool offline;
  Duration minSubmitInterval;
  int maxScoreIncreasePerHour;
  int initialScoreGrace;

  final List<SeasonInfo> _seasons;
  final Map<String, String> _displayNames = <String, String>{};
  final Map<String, Map<String, _FakeScoreRow>> _scoresBySeason =
      <String, Map<String, _FakeScoreRow>>{};
  final List<LeaderboardEntry> _cachedAllTime = <LeaderboardEntry>[];
  DateTime? _cachedAt;

  int submitCalls = 0;
  int fetchCalls = 0;
  final List<String> anomalyLog = <String>[];

  static const Set<String> _bannedWords = <String>{
    'fuck',
    'shit',
    'bitch',
    'asshole',
    'cunt',
  };

  void seedScore({
    required String seasonId,
    required String userId,
    required String displayName,
    required int score,
    required int franchiseCount,
    required DateTime updatedAt,
  }) {
    _displayNames[userId] = displayName;
    final board = _scoresBySeason.putIfAbsent(
      seasonId,
      () => <String, _FakeScoreRow>{},
    );
    board[userId] = _FakeScoreRow(
      userId: userId,
      lifetimeScore: score,
      franchiseCount: franchiseCount,
      updatedAt: updatedAt.toUtc(),
    );
  }

  @override
  Future<List<SeasonInfo>> fetchSeasons() async {
    if (offline) return List<SeasonInfo>.unmodifiable(_seasons);
    return List<SeasonInfo>.unmodifiable(_seasons);
  }

  @override
  Future<LeaderboardFetchResult> fetchLeaderboard({
    required String seasonId,
    int limit = 50,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    fetchCalls++;
    if (offline) {
      return LeaderboardFetchResult(
        entries: seasonId == SeasonInfo.allTimeId
            ? List<LeaderboardEntry>.unmodifiable(_cachedAllTime)
            : const <LeaderboardEntry>[],
        seasonId: seasonId,
        fromCache: _cachedAllTime.isNotEmpty,
        isOffline: true,
        fetchedAt: _cachedAt,
        errorMessage: 'Offline',
      );
    }

    final ranked = _computeRanked(seasonId);
    final safeOffset = math.max(0, offset);
    final safeLimit = limit.clamp(1, 100);
    final page = ranked.skip(safeOffset).take(safeLimit).toList();
    if (seasonId == SeasonInfo.allTimeId) {
      _cachedAllTime
        ..clear()
        ..addAll(ranked);
      _cachedAt = _clock.now();
    }
    return LeaderboardFetchResult(
      entries: page,
      seasonId: seasonId,
      fetchedAt: _clock.now(),
    );
  }

  @override
  Future<MyRankInfo?> fetchMyRank({required String seasonId}) async {
    if (offline || currentUserId == null) return null;
    final ranked = _computeRanked(seasonId);
    for (final entry in ranked) {
      if (entry.isMe) {
        return MyRankInfo(
          rank: entry.rank,
          displayName: entry.displayName,
          country: entry.country,
          lifetimeScore: entry.lifetimeScore,
          franchiseCount: entry.franchiseCount,
          updatedAt: entry.updatedAt,
        );
      }
    }
    return null;
  }

  @override
  Future<ScoreSubmitResult> submitScore({
    required int score,
    required int franchiseCount,
    required DateTime clientTimestamp,
  }) async {
    submitCalls++;
    if (currentUserId == null) {
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.unauthorized,
        message: 'Not signed in.',
      );
    }
    if (offline) {
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.offline,
        message: 'Offline',
      );
    }
    if (score < 0 || score > ScoreCalculator.maxValidScore) {
      anomalyLog.add('invalid_score_range');
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.rejectedAnomaly,
        message: 'Score out of range.',
      );
    }

    final now = _clock.now();
    final allTime = _scoresBySeason.putIfAbsent(
      SeasonInfo.allTimeId,
      () => <String, _FakeScoreRow>{},
    );
    final existing = allTime[currentUserId!];
    if (existing != null) {
      final elapsed = now.difference(existing.updatedAt);
      if (elapsed < minSubmitInterval) {
        return ScoreSubmitResult(
          status: ScoreSubmitStatus.rateLimited,
          retryAfter: minSubmitInterval - elapsed,
          message: 'Rate limited',
        );
      }
      final elapsedHours = math.max(elapsed.inSeconds / 3600.0, 1.0 / 60.0);
      final maxDelta = (maxScoreIncreasePerHour * elapsedHours + 1500).ceil();
      if (score - existing.lifetimeScore > maxDelta) {
        anomalyLog.add('score_increase_exceeds_limit');
        return const ScoreSubmitResult(
          status: ScoreSubmitStatus.rejectedAnomaly,
          message: 'Score rejected as implausible.',
        );
      }
    } else if (score > initialScoreGrace) {
      anomalyLog.add('initial_score_exceeds_grace');
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.rejectedAnomaly,
        message: 'Initial score rejected as implausible.',
      );
    }

    _displayNames.putIfAbsent(
      currentUserId!,
      () => 'Chai Seller #${(currentUserId!.hashCode.abs() % 9000) + 1000}',
    );

    for (final season in _seasons.where((s) => s.isActive)) {
      final board = _scoresBySeason.putIfAbsent(
        season.id,
        () => <String, _FakeScoreRow>{},
      );
      final current = board[currentUserId!];
      if (current == null) {
        board[currentUserId!] = _FakeScoreRow(
          userId: currentUserId!,
          lifetimeScore: score,
          franchiseCount: franchiseCount,
          updatedAt: now,
        );
      } else {
        // Scores never decrease within a season.
        current.lifetimeScore = math.max(current.lifetimeScore, score);
        current.franchiseCount = math.max(
          current.franchiseCount,
          franchiseCount,
        );
        current.updatedAt = now;
      }
    }

    return ScoreSubmitResult(
      status: ScoreSubmitStatus.accepted,
      serverTime: now,
    );
  }

  @override
  Future<DisplayNameResult> setDisplayName(String desiredName) async {
    if (offline) {
      return const DisplayNameResult(
        success: false,
        isOffline: true,
        errorMessage: 'Offline',
      );
    }
    if (currentUserId == null) {
      return const DisplayNameResult(
        success: false,
        errorMessage: 'Not signed in.',
      );
    }
    final cleaned = desiredName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.length < 3 || cleaned.length > 24) {
      return const DisplayNameResult(
        success: false,
        errorMessage: 'Display name must be between 3 and 24 characters.',
      );
    }
    final lower = cleaned.toLowerCase();
    for (final word in _bannedWords) {
      if (lower.contains(word)) {
        return const DisplayNameResult(
          success: false,
          errorMessage: 'Display name contains disallowed language.',
        );
      }
    }
    var candidate = cleaned;
    final takenByOther = _displayNames.entries.any(
      (e) =>
          e.key != currentUserId &&
          e.value.toLowerCase() == candidate.toLowerCase(),
    );
    if (takenByOther) {
      candidate = '${cleaned.substring(0, math.min(cleaned.length, 19))} #1234';
    }
    _displayNames[currentUserId!] = candidate;
    return DisplayNameResult(success: true, displayName: candidate);
  }

  List<LeaderboardEntry> _computeRanked(String seasonId) {
    final board = _scoresBySeason[seasonId];
    if (board == null || board.isEmpty) return const <LeaderboardEntry>[];
    final rows = board.values.toList()
      ..sort((a, b) {
        final byScore = b.lifetimeScore.compareTo(a.lifetimeScore);
        if (byScore != 0) return byScore;
        return a.updatedAt.compareTo(b.updatedAt);
      });

    final result = <LeaderboardEntry>[];
    int currentRank = 0;
    int? lastScore;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (lastScore == null || row.lifetimeScore != lastScore) {
        currentRank = i + 1;
        lastScore = row.lifetimeScore;
      }
      result.add(
        LeaderboardEntry(
          rank: currentRank,
          displayName: _displayNames[row.userId] ?? 'Chai Seller #1234',
          lifetimeScore: row.lifetimeScore,
          franchiseCount: row.franchiseCount,
          updatedAt: row.updatedAt,
          isMe: row.userId == currentUserId,
        ),
      );
    }
    return result;
  }
}
