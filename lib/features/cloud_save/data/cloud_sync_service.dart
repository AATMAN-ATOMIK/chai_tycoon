import 'dart:convert';
import 'dart:math' as math;

import 'package:chai_tycoon/features/cloud_save/data/cloud_save_repository.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/constants/supabase_config.dart';
import '../../../core/services/auth/auth_repository.dart';
import '../../../core/services/purchases/purchase_service.dart';
import '../../../core/services/storage/storage_service.dart';
import '../../../core/utils/clock.dart';
import '../../game/domain/game_state.dart';
import '../../game/domain/score_calculator.dart';
import '../domain/cloud_save_record.dart';
import '../domain/save_conflict_resolver.dart';

/// Triggers that are allowed to initiate a cloud save push.
///
/// The 10-second local autosave intentionally has NO trigger here.
enum CloudSyncTrigger { paused, franchise, proPurchase, periodic, manual, pull }

/// High-level sync status suitable for non-blocking settings display.
enum CloudSyncState {
  idle,
  signedOut,
  syncing,
  synced,
  offline,
  conflict,
  error,
  notConfigured,
}

/// Persisted metadata tracking optimistic concurrency, dirty state, and backoff.
final class CloudSyncMetadata {
  const CloudSyncMetadata({
    this.userId,
    this.lastSyncedRevision,
    this.lastSyncedFingerprint,
    this.hasPendingUpload = false,
    this.consecutiveFailures = 0,
    this.nextRetryAt,
    this.lastSuccessfulSyncAt,
  });

  final String? userId;
  final int? lastSyncedRevision;
  final String? lastSyncedFingerprint;
  final bool hasPendingUpload;
  final int consecutiveFailures;
  final DateTime? nextRetryAt;
  final DateTime? lastSuccessfulSyncAt;

  CloudSyncMetadata copyWith({
    String? userId,
    bool clearUserId = false,
    int? lastSyncedRevision,
    bool clearRevision = false,
    String? lastSyncedFingerprint,
    bool clearFingerprint = false,
    bool? hasPendingUpload,
    int? consecutiveFailures,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    DateTime? lastSuccessfulSyncAt,
    bool clearLastSuccessfulSyncAt = false,
  }) {
    return CloudSyncMetadata(
      userId: clearUserId ? null : (userId ?? this.userId),
      lastSyncedRevision: clearRevision
          ? null
          : (lastSyncedRevision ?? this.lastSyncedRevision),
      lastSyncedFingerprint: clearFingerprint
          ? null
          : (lastSyncedFingerprint ?? this.lastSyncedFingerprint),
      hasPendingUpload: hasPendingUpload ?? this.hasPendingUpload,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      nextRetryAt: clearNextRetryAt ? null : (nextRetryAt ?? this.nextRetryAt),
      lastSuccessfulSyncAt: clearLastSuccessfulSyncAt
          ? null
          : (lastSuccessfulSyncAt ?? this.lastSuccessfulSyncAt),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userId': userId,
      'lastSyncedRevision': lastSyncedRevision,
      'lastSyncedFingerprint': lastSyncedFingerprint,
      'hasPendingUpload': hasPendingUpload,
      'consecutiveFailures': consecutiveFailures,
      'nextRetryAtMs': nextRetryAt?.toUtc().millisecondsSinceEpoch,
      'lastSuccessfulSyncAtMs': lastSuccessfulSyncAt
          ?.toUtc()
          .millisecondsSinceEpoch,
    };
  }

  factory CloudSyncMetadata.fromJson(Map<String, dynamic> json) {
    DateTime? parseTs(Object? raw) {
      if (raw is! num || !raw.toDouble().isFinite) return null;
      return DateTime.fromMillisecondsSinceEpoch(raw.truncate(), isUtc: true);
    }

    return CloudSyncMetadata(
      userId: json['userId'] is String ? json['userId'] as String : null,
      lastSyncedRevision: json['lastSyncedRevision'] is num
          ? (json['lastSyncedRevision'] as num).toInt()
          : null,
      lastSyncedFingerprint: json['lastSyncedFingerprint'] is String
          ? json['lastSyncedFingerprint'] as String
          : null,
      hasPendingUpload: json['hasPendingUpload'] == true,
      consecutiveFailures: json['consecutiveFailures'] is num
          ? math.max(0, (json['consecutiveFailures'] as num).toInt())
          : 0,
      nextRetryAt: parseTs(json['nextRetryAtMs']),
      lastSuccessfulSyncAt: parseTs(json['lastSuccessfulSyncAtMs']),
    );
  }
}

/// Pending save conflict requiring explicit player choice.
final class PendingSaveConflict {
  const PendingSaveConflict({
    required this.localState,
    required this.remoteRecord,
    required this.remoteState,
    required this.reason,
  });

  final GameState localState;
  final CloudSaveRecord remoteRecord;
  final GameState remoteState;
  final String reason;
}

enum CloudSyncOutcomeType {
  skipped,
  pushed,
  appliedRemote,
  needsUserChoice,
  offline,
  error,
}

final class CloudSyncOutcome {
  const CloudSyncOutcome({
    required this.type,
    this.remoteState,
    this.conflict,
    this.message,
  });

  final CloudSyncOutcomeType type;
  final GameState? remoteState;
  final PendingSaveConflict? conflict;
  final String? message;
}

/// Orchestrates dirty detection, optimistic-concurrency pushes, offline queueing,
/// exponential backoff, conflict resolution, and Pro entitlement re-verification.
final class CloudSyncService {
  CloudSyncService({
    required this._storage,
    required this._auth,
    required this._repository,
    required this._purchases,
    required this._clock,
    this.isConfigured = true,
  });

  final StorageService _storage;
  final AuthRepository _auth;
  final CloudSaveRepository _repository;
  final PurchaseService _purchases;
  final Clock _clock;
  final bool isConfigured;

  CloudSyncMetadata _meta = const CloudSyncMetadata();
  bool _metaLoaded = false;
  bool _inFlight = false;
  DateTime? _lastPeriodicAttemptAt;
  CloudSyncState _status = CloudSyncState.idle;
  String? _lastError;

  CloudSyncMetadata get metadata => _meta;
  CloudSyncState get status {
    if (!isConfigured) return CloudSyncState.notConfigured;
    if (_auth.currentUser == null) return CloudSyncState.signedOut;
    return _status;
  }

  String? get lastError => _lastError;

  /// Pure deterministic fingerprint of gameplay state, excluding `lastSavedAtMs`
  /// so timer-based local saves do not trigger redundant cloud uploads.
  static String computeFingerprint(GameState state) {
    final json = Map<String, dynamic>.from(state.toJson())
      ..remove('lastSavedAtMs');
    return jsonEncode(_canonicalize(json));
  }

  static Object? _canonicalize(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return <String, Object?>{
        for (final key in keys) key: _canonicalize(value[key]),
      };
    }
    if (value is List) {
      return value.map(_canonicalize).toList();
    }
    return value;
  }

  /// Computes exponential backoff duration for the given 1-based failure count.
  static Duration computeBackoff(int failureCount) {
    if (failureCount <= 0) return Duration.zero;
    final exponent = math.min(failureCount - 1, 10);
    final rawMs =
        SupabaseConfig.initialBackoff.inMilliseconds * (1 << exponent);
    final cappedMs = math.min(rawMs, SupabaseConfig.maxBackoff.inMilliseconds);
    return Duration(milliseconds: cappedMs);
  }

  Future<void> loadMetadata() async {
    if (_metaLoaded) return;
    _metaLoaded = true;
    try {
      final raw = await _storage.readString(StorageKeys.cloudSyncMeta);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _meta = CloudSyncMetadata.fromJson(decoded);
      }
    } on FormatException {
      _meta = const CloudSyncMetadata();
    }
  }

  Future<void> _saveMetadata(CloudSyncMetadata next) async {
    _meta = next;
    try {
      await _storage.writeString(
        StorageKeys.cloudSyncMeta,
        jsonEncode(next.toJson()),
      );
    } catch (_) {
      // Never block gameplay if metadata persistence fails.
    }
  }

  /// Clears stored sync metadata (e.g. after account deletion or switching user).
  Future<void> resetMetadata() async {
    _metaLoaded = true;
    _lastPeriodicAttemptAt = null;
    _lastError = null;
    _status = isConfigured ? CloudSyncState.idle : CloudSyncState.notConfigured;
    await _saveMetadata(const CloudSyncMetadata());
  }

  /// Resolves the authoritative `isPro` flag from the store service.
  ///
  /// When [fromCloud] is true, cloud `isPro` is NEVER trusted: only a positive
  /// store confirmation yields `true`.
  Future<bool> resolveVerifiedIsPro({
    required bool currentLocalIsPro,
    required bool fromCloud,
  }) async {
    try {
      final verified = await _purchases.verifyProEntitlement();
      if (verified != null) return verified;
      return fromCloud ? false : currentLocalIsPro;
    } catch (_) {
      return fromCloud ? false : currentLocalIsPro;
    }
  }

  /// Pulls the cloud save for the current signed-in user (e.g. on launch,
  /// first sign-in, or switching to an already-linked account) and reconciles
  /// with [local].
  ///
  /// When [uploadIfMissing] is true and no cloud save exists yet, automatically
  /// uploads [local] to back up the player's existing progress.
  Future<CloudSyncOutcome> pullAndReconcile({
    required GameState local,
    bool forceReplaceLocal = false,
    bool uploadIfMissing = false,
  }) async {
    if (!isConfigured) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }
    await loadMetadata();
    final user = _auth.currentUser;
    if (user == null) {
      _status = CloudSyncState.signedOut;
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }

    if (_inFlight) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }
    _inFlight = true;
    _status = CloudSyncState.syncing;

    try {
      final fetch = await _repository.fetchSave(userId: user.userId);
      if (!fetch.success) {
        await _recordFailure(
          offline: fetch.isOffline,
          message: fetch.errorMessage,
          markDirty: _meta.hasPendingUpload,
        );
        return CloudSyncOutcome(
          type: fetch.isOffline
              ? CloudSyncOutcomeType.offline
              : CloudSyncOutcomeType.error,
          message: fetch.errorMessage,
        );
      }

      final remote = fetch.record;
      if (remote == null) {
        // No cloud save exists yet; clear stale revision if switching users.
        if (_meta.userId != user.userId) {
          await _saveMetadata(
            CloudSyncMetadata(userId: user.userId, hasPendingUpload: true),
          );
        }
        if (uploadIfMissing) {
          final push = await _repository.pushSave(
            record: _toRecord(userId: user.userId, state: local),
            expectedRevision: null,
          );
          if (push.status == CloudPushStatus.success) {
            await _markSynced(
              userId: user.userId,
              revision: push.record?.revision ?? 0,
              state: local,
            );
            return const CloudSyncOutcome(type: CloudSyncOutcomeType.pushed);
          }
          await _recordFailure(
            offline: push.status == CloudPushStatus.offline,
            message: push.errorMessage,
            markDirty: true,
          );
          return CloudSyncOutcome(
            type: push.status == CloudPushStatus.offline
                ? CloudSyncOutcomeType.offline
                : CloudSyncOutcomeType.error,
            message: push.errorMessage,
          );
        }
        _status = CloudSyncState.idle;
        return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
      }

      final verifiedIsPro = await resolveVerifiedIsPro(
        currentLocalIsPro: local.isPro,
        fromCloud: true,
      );
      final remoteState = remote.toGameState(
        fallbackNow: _clock.now(),
        verifiedIsPro: verifiedIsPro,
      );

      if (forceReplaceLocal) {
        await _markSynced(
          userId: user.userId,
          revision: remote.revision,
          state: remoteState,
        );
        return CloudSyncOutcome(
          type: CloudSyncOutcomeType.appliedRemote,
          remoteState: remoteState,
        );
      }

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remoteState,
      );
      return await _applyConflictDecision(
        userId: user.userId,
        local: local,
        remoteRecord: remote,
        remoteState: remoteState,
        decision: decision,
      );
    } finally {
      _inFlight = false;
    }
  }

  /// Pushes [state] if permitted by [trigger], dirty state, and backoff window.
  Future<CloudSyncOutcome> pushIfNeeded({
    required GameState state,
    required CloudSyncTrigger trigger,
    bool force = false,
  }) async {
    if (!isConfigured) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }
    await loadMetadata();

    final now = _clock.now();
    final fingerprint = computeFingerprint(state);
    final isDirty =
        _meta.hasPendingUpload ||
        _meta.lastSyncedFingerprint == null ||
        _meta.lastSyncedFingerprint != fingerprint;

    // Reset metadata if session switched to a different user.
    final user = _auth.currentUser;
    if (user == null) {
      if (isDirty && !_meta.hasPendingUpload) {
        await _saveMetadata(_meta.copyWith(hasPendingUpload: true));
      }
      _status = CloudSyncState.signedOut;
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }

    final userChanged = _meta.userId != null && _meta.userId != user.userId;
    if (userChanged) {
      await _saveMetadata(
        CloudSyncMetadata(userId: user.userId, hasPendingUpload: isDirty),
      );
    }

    if (!force && !isDirty) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }

    if (!force && trigger == CloudSyncTrigger.periodic) {
      final last = _lastPeriodicAttemptAt;
      if (last != null &&
          now.difference(last) < SupabaseConfig.periodicSyncInterval) {
        return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
      }
    }

    if (!force &&
        _meta.nextRetryAt != null &&
        now.isBefore(_meta.nextRetryAt!)) {
      if (!_meta.hasPendingUpload) {
        await _saveMetadata(_meta.copyWith(hasPendingUpload: true));
      }
      return const CloudSyncOutcome(
        type: CloudSyncOutcomeType.offline,
        message: 'Waiting for retry backoff window.',
      );
    }

    if (_inFlight) {
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.skipped);
    }

    _inFlight = true;
    if (trigger == CloudSyncTrigger.periodic) {
      _lastPeriodicAttemptAt = now;
    }
    _status = CloudSyncState.syncing;

    try {
      final expectedRevision = userChanged ? null : _meta.lastSyncedRevision;
      final record = _toRecord(userId: user.userId, state: state);
      final push = await _repository.pushSave(
        record: record,
        expectedRevision: expectedRevision,
      );

      switch (push.status) {
        case CloudPushStatus.success:
          final stored = push.record;
          await _markSynced(
            userId: user.userId,
            revision:
                stored?.revision ??
                (expectedRevision == null ? 0 : expectedRevision + 1),
            state: state,
          );
          return const CloudSyncOutcome(type: CloudSyncOutcomeType.pushed);

        case CloudPushStatus.conflict:
          var remote = push.record;
          if (remote == null) {
            final fetch = await _repository.fetchSave(userId: user.userId);
            if (!fetch.success) {
              await _recordFailure(
                offline: fetch.isOffline,
                message: fetch.errorMessage,
                markDirty: true,
              );
              return CloudSyncOutcome(
                type: fetch.isOffline
                    ? CloudSyncOutcomeType.offline
                    : CloudSyncOutcomeType.error,
                message: fetch.errorMessage,
              );
            }
            remote = fetch.record;
          }
          if (remote == null) {
            // Row vanished between update and fetch; clear revision so next push inserts.
            await _saveMetadata(
              _meta.copyWith(clearRevision: true, hasPendingUpload: true),
            );
            _status = CloudSyncState.error;
            return const CloudSyncOutcome(
              type: CloudSyncOutcomeType.error,
              message: 'Cloud save missing during conflict recovery.',
            );
          }

          final verifiedIsPro = await resolveVerifiedIsPro(
            currentLocalIsPro: state.isPro,
            fromCloud: true,
          );
          final remoteState = remote.toGameState(
            fallbackNow: _clock.now(),
            verifiedIsPro: verifiedIsPro,
          );
          final decision = SaveConflictResolver.resolve(
            local: state,
            remote: remoteState,
          );
          return await _applyConflictDecision(
            userId: user.userId,
            local: state,
            remoteRecord: remote,
            remoteState: remoteState,
            decision: decision,
          );

        case CloudPushStatus.offline:
          await _recordFailure(
            offline: true,
            message: push.errorMessage,
            markDirty: true,
          );
          return CloudSyncOutcome(
            type: CloudSyncOutcomeType.offline,
            message: push.errorMessage,
          );

        case CloudPushStatus.unauthorized:
          await _recordFailure(
            offline: false,
            message: push.errorMessage ?? 'Unauthorized',
            markDirty: true,
          );
          return CloudSyncOutcome(
            type: CloudSyncOutcomeType.error,
            message: push.errorMessage ?? 'Unauthorized',
          );

        case CloudPushStatus.error:
          await _recordFailure(
            offline: false,
            message: push.errorMessage,
            markDirty: true,
          );
          return CloudSyncOutcome(
            type: CloudSyncOutcomeType.error,
            message: push.errorMessage,
          );
      }
    } finally {
      _inFlight = false;
    }
  }

  /// Explicitly keeps the local save during a pending user-choice conflict.
  Future<CloudSyncOutcome> resolveConflictUseLocal({
    required GameState local,
    required PendingSaveConflict conflict,
  }) async {
    await loadMetadata();
    final user = _auth.currentUser;
    if (user == null) {
      return const CloudSyncOutcome(
        type: CloudSyncOutcomeType.error,
        message: 'Sign in required.',
      );
    }

    _status = CloudSyncState.syncing;
    final push = await _repository.pushSave(
      record: _toRecord(userId: user.userId, state: local),
      expectedRevision: conflict.remoteRecord.revision,
    );
    if (push.status == CloudPushStatus.success) {
      await _markSynced(
        userId: user.userId,
        revision: push.record?.revision ?? conflict.remoteRecord.revision + 1,
        state: local,
      );
      return const CloudSyncOutcome(type: CloudSyncOutcomeType.pushed);
    }

    await _recordFailure(
      offline: push.status == CloudPushStatus.offline,
      message: push.errorMessage,
      markDirty: true,
    );
    return CloudSyncOutcome(
      type: push.status == CloudPushStatus.offline
          ? CloudSyncOutcomeType.offline
          : CloudSyncOutcomeType.error,
      message: push.errorMessage,
    );
  }

  /// Explicitly adopts the remote save during a pending user-choice conflict,
  /// always enforcing store-verified `isPro`.
  Future<CloudSyncOutcome> resolveConflictUseRemote({
    required PendingSaveConflict conflict,
    required bool currentLocalIsPro,
  }) async {
    await loadMetadata();
    final user = _auth.currentUser;
    final verifiedIsPro = await resolveVerifiedIsPro(
      currentLocalIsPro: currentLocalIsPro,
      fromCloud: true,
    );
    final applied = conflict.remoteRecord.toGameState(
      fallbackNow: _clock.now(),
      verifiedIsPro: verifiedIsPro,
    );
    await _markSynced(
      userId: user?.userId ?? conflict.remoteRecord.userId,
      revision: conflict.remoteRecord.revision,
      state: applied,
    );
    return CloudSyncOutcome(
      type: CloudSyncOutcomeType.appliedRemote,
      remoteState: applied,
    );
  }

  Future<CloudSyncOutcome> _applyConflictDecision({
    required String userId,
    required GameState local,
    required CloudSaveRecord remoteRecord,
    required GameState remoteState,
    required SaveConflictDecision decision,
  }) async {
    switch (decision.outcome) {
      case CloudConflictOutcome.useRemote:
        await _markSynced(
          userId: userId,
          revision: remoteRecord.revision,
          state: remoteState,
        );
        return CloudSyncOutcome(
          type: CloudSyncOutcomeType.appliedRemote,
          remoteState: remoteState,
          message: decision.reason,
        );

      case CloudConflictOutcome.useLocal:
        // Re-push local against the fetched remote revision.
        final retry = await _repository.pushSave(
          record: _toRecord(userId: userId, state: local),
          expectedRevision: remoteRecord.revision,
        );
        if (retry.status == CloudPushStatus.success) {
          await _markSynced(
            userId: userId,
            revision: retry.record?.revision ?? remoteRecord.revision + 1,
            state: local,
          );
          return CloudSyncOutcome(
            type: CloudSyncOutcomeType.pushed,
            message: decision.reason,
          );
        }
        await _recordFailure(
          offline: retry.status == CloudPushStatus.offline,
          message: retry.errorMessage,
          markDirty: true,
        );
        return CloudSyncOutcome(
          type: retry.status == CloudPushStatus.offline
              ? CloudSyncOutcomeType.offline
              : CloudSyncOutcomeType.error,
          message: retry.errorMessage,
        );

      case CloudConflictOutcome.needsUserChoice:
        _status = CloudSyncState.conflict;
        return CloudSyncOutcome(
          type: CloudSyncOutcomeType.needsUserChoice,
          conflict: PendingSaveConflict(
            localState: local,
            remoteRecord: remoteRecord,
            remoteState: remoteState,
            reason: decision.reason,
          ),
          message: decision.reason,
        );
    }
  }

  CloudSaveRecord _toRecord({
    required String userId,
    required GameState state,
  }) {
    return CloudSaveRecord(
      userId: userId,
      saveJson: state.toJson(),
      schemaVersion: state.schemaVersion,
      revision: _meta.lastSyncedRevision ?? 0,
      franchiseCount: state.franchiseCount,
      lifetimeScore: ScoreCalculator.computeLifetimeScore(
        state.totalCoinsEarnedAllTime,
      ),
      isProClaimed: state.isPro,
    );
  }

  Future<void> _markSynced({
    required String userId,
    required int revision,
    required GameState state,
  }) async {
    _status = CloudSyncState.synced;
    _lastError = null;
    await _saveMetadata(
      CloudSyncMetadata(
        userId: userId,
        lastSyncedRevision: revision,
        lastSyncedFingerprint: computeFingerprint(state),
        hasPendingUpload: false,
        consecutiveFailures: 0,
        lastSuccessfulSyncAt: _clock.now(),
      ),
    );
  }

  Future<void> _recordFailure({
    required bool offline,
    required String? message,
    required bool markDirty,
  }) async {
    final failures = _meta.consecutiveFailures + 1;
    final delay = computeBackoff(failures);
    _status = offline ? CloudSyncState.offline : CloudSyncState.error;
    _lastError = message;
    await _saveMetadata(
      _meta.copyWith(
        hasPendingUpload: markDirty,
        consecutiveFailures: failures,
        nextRetryAt: _clock.now().add(delay),
      ),
    );
  }
}
