import '../domain/cloud_save_record.dart';
import 'cloud_save_repository.dart';

/// Deterministic in-memory [CloudSaveRepository] for unit and integration tests.
final class FakeCloudSaveRepository implements CloudSaveRepository {
  FakeCloudSaveRepository({
    Map<String, CloudSaveRecord>? initialRecords,
    this.offline = false,
    this.shouldError = false,
    this.errorMessage = 'Simulated cloud error',
  }) : _records = Map<String, CloudSaveRecord>.from(
         initialRecords ?? const <String, CloudSaveRecord>{},
       );

  final Map<String, CloudSaveRecord> _records;
  bool offline;
  bool shouldError;
  String errorMessage;

  int fetchCalls = 0;
  int pushCalls = 0;
  final List<int?> pushedExpectedRevisions = <int?>[];

  /// Test helper to inspect or mutate the server row directly (simulating another device).
  CloudSaveRecord? peek(String userId) => _records[userId];

  void seed(CloudSaveRecord record) {
    _records[record.userId] = record;
  }

  void clearUser(String userId) {
    _records.remove(userId);
  }

  @override
  Future<CloudFetchResult> fetchSave({required String userId}) async {
    fetchCalls++;
    if (offline) {
      return const CloudFetchResult(
        success: false,
        isOffline: true,
        errorMessage: 'Offline',
      );
    }
    if (shouldError) {
      return CloudFetchResult(success: false, errorMessage: errorMessage);
    }
    return CloudFetchResult(success: true, record: _records[userId]);
  }

  @override
  Future<CloudPushResult> pushSave({
    required CloudSaveRecord record,
    required int? expectedRevision,
  }) async {
    pushCalls++;
    pushedExpectedRevisions.add(expectedRevision);

    if (offline) {
      return const CloudPushResult(
        status: CloudPushStatus.offline,
        errorMessage: 'Offline',
      );
    }
    if (shouldError) {
      return CloudPushResult(
        status: CloudPushStatus.error,
        errorMessage: errorMessage,
      );
    }

    final existing = _records[record.userId];
    if (expectedRevision == null) {
      if (existing != null) {
        return CloudPushResult(
          status: CloudPushStatus.conflict,
          record: existing,
        );
      }
      final stored = CloudSaveRecord(
        userId: record.userId,
        saveJson: Map<String, dynamic>.from(record.saveJson),
        schemaVersion: record.schemaVersion,
        revision: 0,
        franchiseCount: record.franchiseCount,
        lifetimeScore: record.lifetimeScore,
        isProClaimed: record.isProClaimed,
        updatedAt: DateTime.now().toUtc(),
      );
      _records[record.userId] = stored;
      return CloudPushResult(status: CloudPushStatus.success, record: stored);
    }

    if (existing == null || existing.revision != expectedRevision) {
      return CloudPushResult(
        status: CloudPushStatus.conflict,
        record: existing,
      );
    }

    final stored = CloudSaveRecord(
      userId: record.userId,
      saveJson: Map<String, dynamic>.from(record.saveJson),
      schemaVersion: record.schemaVersion,
      revision: expectedRevision + 1,
      franchiseCount: record.franchiseCount,
      lifetimeScore: record.lifetimeScore,
      isProClaimed: record.isProClaimed,
      updatedAt: DateTime.now().toUtc(),
    );
    _records[record.userId] = stored;
    return CloudPushResult(status: CloudPushStatus.success, record: stored);
  }
}
