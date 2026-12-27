/// Pure-Dart models for the leaderboard feature.
final class SeasonInfo {
  const SeasonInfo({
    required this.id,
    required this.cadence,
    required this.startsAt,
    this.endsAt,
    required this.isActive,
  });

  static const String allTimeId = 'all_time';

  final String id;
  final String cadence;
  final DateTime startsAt;
  final DateTime? endsAt;
  final bool isActive;

  factory SeasonInfo.fromJson(Map<String, dynamic> json) {
    return SeasonInfo(
      id: json['id'] is String ? json['id'] as String : allTimeId,
      cadence: json['cadence'] is String ? json['cadence'] as String : 'weekly',
      startsAt: _parseDate(json['starts_at']) ?? DateTime.utc(2026, 1, 1),
      endsAt: _parseDate(json['ends_at']),
      isActive: json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'cadence': cadence,
    'starts_at': startsAt.toUtc().toIso8601String(),
    'ends_at': endsAt?.toUtc().toIso8601String(),
    'is_active': isActive,
  };
}

final class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.displayName,
    required this.lifetimeScore,
    required this.franchiseCount,
    required this.updatedAt,
    this.country,
    this.isMe = false,
  });

  final int rank;
  final String displayName;
  final String? country;
  final int lifetimeScore;
  final int franchiseCount;
  final DateTime updatedAt;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: _toInt(json['rank'], fallback: 0),
      displayName: json['display_name'] is String
          ? json['display_name'] as String
          : 'Chai Seller #0000',
      country: json['country'] is String ? json['country'] as String : null,
      lifetimeScore: _toInt(json['lifetime_score'], fallback: 0),
      franchiseCount: _toInt(json['franchise_count'], fallback: 0),
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.utc(2026, 1, 1),
      isMe: json['is_me'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'rank': rank,
    'display_name': displayName,
    'country': country,
    'lifetime_score': lifetimeScore,
    'franchise_count': franchiseCount,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'is_me': isMe,
  };
}

final class MyRankInfo {
  const MyRankInfo({
    required this.rank,
    required this.displayName,
    required this.lifetimeScore,
    required this.franchiseCount,
    required this.updatedAt,
    this.country,
  });

  final int rank;
  final String displayName;
  final String? country;
  final int lifetimeScore;
  final int franchiseCount;
  final DateTime updatedAt;

  factory MyRankInfo.fromJson(Map<String, dynamic> json) {
    return MyRankInfo(
      rank: _toInt(json['rank'], fallback: 0),
      displayName: json['display_name'] is String
          ? json['display_name'] as String
          : 'Chai Seller #0000',
      country: json['country'] is String ? json['country'] as String : null,
      lifetimeScore: _toInt(json['lifetime_score'], fallback: 0),
      franchiseCount: _toInt(json['franchise_count'], fallback: 0),
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.utc(2026, 1, 1),
    );
  }
}

final class LeaderboardFetchResult {
  const LeaderboardFetchResult({
    required this.entries,
    required this.seasonId,
    this.fromCache = false,
    this.isOffline = false,
    this.fetchedAt,
    this.errorMessage,
  });

  final List<LeaderboardEntry> entries;
  final String seasonId;
  final bool fromCache;
  final bool isOffline;
  final DateTime? fetchedAt;
  final String? errorMessage;

  bool get isEmptyOffline => entries.isEmpty && isOffline;
}

enum ScoreSubmitStatus {
  accepted,
  rateLimited,
  rejectedAnomaly,
  offline,
  unauthorized,
  skipped,
  error,
}

final class ScoreSubmitResult {
  const ScoreSubmitResult({
    required this.status,
    this.retryAfter,
    this.message,
    this.serverTime,
  });

  final ScoreSubmitStatus status;
  final Duration? retryAfter;
  final String? message;
  final DateTime? serverTime;
}

final class DisplayNameResult {
  const DisplayNameResult({
    required this.success,
    this.displayName,
    this.isOffline = false,
    this.errorMessage,
  });

  final bool success;
  final String? displayName;
  final bool isOffline;
  final String? errorMessage;
}

int _toInt(Object? raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num && raw.toDouble().isFinite) return raw.truncate();
  return fallback;
}

DateTime? _parseDate(Object? raw) {
  if (raw is DateTime) return raw.toUtc();
  if (raw is String) return DateTime.tryParse(raw)?.toUtc();
  return null;
}
