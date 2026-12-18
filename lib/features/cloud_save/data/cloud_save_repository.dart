import '../domain/cloud_save_record.dart';

/// Result status returned by [CloudSaveRepository.pushSave].
enum CloudPushStatus {
  /// Save written to cloud with a new monotonically increasing revision.
  success,

  /// Optimistic concurrency mismatch (or existing row on initial insert).
  conflict,

  /// Transient network / timeout failure; caller should keep queued & back off.
  offline,

  /// No valid auth session; caller should retry after auth is available.
  unauthorized,

  /// Non-retryable or unexpected backend error.
  error,
}

final class CloudPushResult {
  const CloudPushResult({
    required this.status,
    this.record,
    this.errorMessage,
  });

  final CloudPushStatus status;

  /// On [CloudPushStatus.success], the newly stored record.
  /// On [CloudPushStatus.conflict], the latest remote record if fetched.
  final CloudSaveRecord? record;

  final String? errorMessage;
}

final class CloudFetchResult {
  const CloudFetchResult({
    required this.success,
    this.record,
    this.isOffline = false,
    this.errorMessage,
  });

  final bool success;
  final CloudSaveRecord? record;
  final bool isOffline;
  final String? errorMessage;
}

/// Abstract cloud backup repository for `public.game_saves`.
abstract interface class CloudSaveRepository {
  /// Fetches the current user's cloud save, or `null` if none exists yet.
  Future<CloudFetchResult> fetchSave({required String userId});

  /// Writes [record] using optimistic concurrency.
  ///
  /// When [expectedRevision] is `null`, inserts a new row (revision `0`).
  /// When [expectedRevision] is provided, updates strictly where
  /// `user_id = record.userId AND revision = expectedRevision`, setting
  /// `revision = expectedRevision + 1`.
  Future<CloudPushResult> pushSave({
    required CloudSaveRecord record,
    required int? expectedRevision,
  });
}
