import '../domain/leaderboard_models.dart';

/// Abstract repository for leaderboards, seasons, score submissions, and
/// public display names. Implementations must never throw on network failure.
abstract interface class LeaderboardRepository {
  Future<List<SeasonInfo>> fetchSeasons();

  Future<LeaderboardFetchResult> fetchLeaderboard({
    required String seasonId,
    int limit = 50,
    int offset = 0,
    bool forceRefresh = false,
  });

  Future<MyRankInfo?> fetchMyRank({required String seasonId});

  Future<ScoreSubmitResult> submitScore({
    required int score,
    required int franchiseCount,
    required DateTime clientTimestamp,
  });

  Future<DisplayNameResult> setDisplayName(String desiredName);
}
