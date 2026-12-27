import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/constants/supabase_config.dart';
import '../../../core/services/storage/storage_service.dart';
import '../../../core/utils/clock.dart';
import '../domain/leaderboard_models.dart';
import 'leaderboard_repository.dart';

/// Supabase-backed [LeaderboardRepository] with local JSON caching and safe
/// offline degradation.
final class SupabaseLeaderboardRepository implements LeaderboardRepository {
  const SupabaseLeaderboardRepository({
    required this._client,
    required this._storage,
    required this._clock,
  });

  final SupabaseClient _client;
  final StorageService _storage;
  final Clock _clock;

  @override
  Future<List<SeasonInfo>> fetchSeasons() async {
    try {
      final rows = await _client
          .from('seasons')
          .select()
          .order('starts_at', ascending: false)
          .timeout(SupabaseConfig.requestTimeout);
      return rows
          .whereType<Map<String, dynamic>>()
          .map(SeasonInfo.fromJson)
          .toList(growable: false);
    } catch (e, st) {
      developer.log(
        'Failed to fetch seasons; returning default all_time.',
        name: 'SupabaseLeaderboardRepository',
        error: e,
        stackTrace: st,
      );
      return <SeasonInfo>[
        SeasonInfo(
          id: SeasonInfo.allTimeId,
          cadence: 'all_time',
          startsAt: DateTime.utc(2026, 1, 1),
          isActive: true,
        ),
      ];
    }
  }

  @override
  Future<LeaderboardFetchResult> fetchLeaderboard({
    required String seasonId,
    int limit = 50,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    try {
      final raw = await _client
          .rpc(
            'get_leaderboard',
            params: <String, dynamic>{
              'p_season_id': seasonId,
              'p_limit': limit,
              'p_offset': offset,
            },
          )
          .timeout(SupabaseConfig.requestTimeout);
      final list = raw is List ? raw : const <dynamic>[];
      final entries = list
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntry.fromJson)
          .toList(growable: false);

      final now = _clock.now();
      if (offset == 0) {
        await _writeCache(seasonId, entries, now);
      }
      return LeaderboardFetchResult(
        entries: entries,
        seasonId: seasonId,
        fetchedAt: now,
      );
    } on TimeoutException {
      return _offlineFallback(seasonId, 'Request timed out.');
    } on SocketException {
      return _offlineFallback(seasonId, 'No internet connection.');
    } catch (e, st) {
      developer.log(
        'Failed to fetch leaderboard for $seasonId.',
        name: 'SupabaseLeaderboardRepository',
        error: e,
        stackTrace: st,
      );
      return _offlineFallback(seasonId, 'Unable to load leaderboard.');
    }
  }

  @override
  Future<MyRankInfo?> fetchMyRank({required String seasonId}) async {
    if (_client.auth.currentSession == null) return null;
    try {
      final raw = await _client
          .rpc(
            'get_my_rank',
            params: <String, dynamic>{'p_season_id': seasonId},
          )
          .timeout(SupabaseConfig.requestTimeout);
      if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
        return MyRankInfo.fromJson(raw.first as Map<String, dynamic>);
      }
      return null;
    } catch (e, st) {
      developer.log(
        'Failed to fetch personal rank.',
        name: 'SupabaseLeaderboardRepository',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  @override
  Future<ScoreSubmitResult> submitScore({
    required int score,
    required int franchiseCount,
    required DateTime clientTimestamp,
  }) async {
    if (_client.auth.currentSession == null) {
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.unauthorized,
        message: 'Not signed in.',
      );
    }
    try {
      final response = await _client.functions
          .invoke(
            'submit-score',
            method: HttpMethod.post,
            body: <String, dynamic>{
              'score': score,
              'franchise_count': franchiseCount,
              'client_timestamp': clientTimestamp.toUtc().toIso8601String(),
            },
          )
          .timeout(SupabaseConfig.requestTimeout);

      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : const <String, dynamic>{};

      if (response.status >= 200 && response.status < 300) {
        final serverTimeRaw = data['server_time'];
        return ScoreSubmitResult(
          status: ScoreSubmitStatus.accepted,
          serverTime: serverTimeRaw is String
              ? DateTime.tryParse(serverTimeRaw)?.toUtc()
              : null,
        );
      }
      if (response.status == 429) {
        final retrySeconds = data['retry_after_seconds'] is num
            ? (data['retry_after_seconds'] as num).toInt()
            : 60;
        return ScoreSubmitResult(
          status: ScoreSubmitStatus.rateLimited,
          retryAfter: Duration(seconds: retrySeconds),
          message: 'Please wait before submitting again.',
        );
      }
      if (response.status == 422 || response.status == 400) {
        return ScoreSubmitResult(
          status: ScoreSubmitStatus.rejectedAnomaly,
          message: data['error'] is String
              ? data['error'] as String
              : 'Score rejected.',
        );
      }
      if (response.status == 401) {
        return const ScoreSubmitResult(
          status: ScoreSubmitStatus.unauthorized,
          message: 'Unauthorized.',
        );
      }
      return ScoreSubmitResult(
        status: ScoreSubmitStatus.error,
        message: 'Server returned status ${response.status}.',
      );
    } on FunctionException catch (e) {
      if (e.status == 429) {
        return const ScoreSubmitResult(
          status: ScoreSubmitStatus.rateLimited,
          retryAfter: Duration(seconds: 60),
          message: 'Rate limited.',
        );
      }
      if (e.status == 422 || e.status == 400) {
        return const ScoreSubmitResult(
          status: ScoreSubmitStatus.rejectedAnomaly,
          message: 'Score rejected.',
        );
      }
      return ScoreSubmitResult(
        status: ScoreSubmitStatus.error,
        message: 'Score submit failed (${e.status}).',
      );
    } on TimeoutException {
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.offline,
        message: 'Request timed out.',
      );
    } on SocketException {
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.offline,
        message: 'No internet connection.',
      );
    } catch (e, st) {
      developer.log(
        'Unexpected error submitting score.',
        name: 'SupabaseLeaderboardRepository',
        error: e,
        stackTrace: st,
      );
      return const ScoreSubmitResult(
        status: ScoreSubmitStatus.error,
        message: 'Unable to submit score right now.',
      );
    }
  }

  @override
  Future<DisplayNameResult> setDisplayName(String desiredName) async {
    if (_client.auth.currentSession == null) {
      return const DisplayNameResult(
        success: false,
        errorMessage: 'Sign in required to change display name.',
      );
    }
    try {
      final result = await _client
          .rpc(
            'set_display_name',
            params: <String, dynamic>{'p_name': desiredName},
          )
          .timeout(SupabaseConfig.requestTimeout);
      if (result is String && result.isNotEmpty) {
        return DisplayNameResult(success: true, displayName: result);
      }
      return const DisplayNameResult(
        success: false,
        errorMessage: 'Could not update display name.',
      );
    } on PostgrestException catch (e) {
      return DisplayNameResult(success: false, errorMessage: e.message);
    } on TimeoutException {
      return const DisplayNameResult(
        success: false,
        isOffline: true,
        errorMessage: 'Request timed out.',
      );
    } on SocketException {
      return const DisplayNameResult(
        success: false,
        isOffline: true,
        errorMessage: 'No internet connection.',
      );
    } catch (e, st) {
      developer.log(
        'Unexpected error updating display name.',
        name: 'SupabaseLeaderboardRepository',
        error: e,
        stackTrace: st,
      );
      return const DisplayNameResult(
        success: false,
        errorMessage: 'Unable to update display name right now.',
      );
    }
  }

  Future<LeaderboardFetchResult> _offlineFallback(
    String seasonId,
    String message,
  ) async {
    final cached = await _readCache(seasonId);
    return LeaderboardFetchResult(
      entries: cached.entries,
      seasonId: seasonId,
      fromCache: cached.entries.isNotEmpty,
      isOffline: true,
      fetchedAt: cached.fetchedAt,
      errorMessage: message,
    );
  }

  Future<void> _writeCache(
    String seasonId,
    List<LeaderboardEntry> entries,
    DateTime fetchedAt,
  ) async {
    try {
      final raw = await _storage.readString(StorageKeys.leaderboardCache);
      final map = raw != null && raw.isNotEmpty
          ? (jsonDecode(raw) as Map<String, dynamic>)
          : <String, dynamic>{};
      map[seasonId] = <String, dynamic>{
        'fetched_at': fetchedAt.toUtc().toIso8601String(),
        'entries': entries.map((e) => e.toJson()).toList(),
      };
      await _storage.writeString(StorageKeys.leaderboardCache, jsonEncode(map));
    } catch (_) {
      // Cache write failure must never disrupt gameplay.
    }
  }

  Future<({List<LeaderboardEntry> entries, DateTime? fetchedAt})> _readCache(
    String seasonId,
  ) async {
    try {
      final raw = await _storage.readString(StorageKeys.leaderboardCache);
      if (raw == null || raw.isEmpty) {
        return (entries: const <LeaderboardEntry>[], fetchedAt: null);
      }
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) {
        return (entries: const <LeaderboardEntry>[], fetchedAt: null);
      }
      final entry = map[seasonId];
      if (entry is! Map<String, dynamic>) {
        return (entries: const <LeaderboardEntry>[], fetchedAt: null);
      }
      final rawList = entry['entries'];
      final entries = rawList is List
          ? rawList
                .whereType<Map<String, dynamic>>()
                .map(LeaderboardEntry.fromJson)
                .toList(growable: false)
          : const <LeaderboardEntry>[];
      final fetchedAt = entry['fetched_at'] is String
          ? DateTime.tryParse(entry['fetched_at'] as String)?.toUtc()
          : null;
      return (entries: entries, fetchedAt: fetchedAt);
    } catch (_) {
      return (entries: const <LeaderboardEntry>[], fetchedAt: null);
    }
  }
}
