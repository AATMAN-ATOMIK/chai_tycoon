import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/supabase_config.dart';
import '../domain/cloud_save_record.dart';
import 'cloud_save_repository.dart';

/// Supabase-backed [CloudSaveRepository] targeting `public.game_saves`.
///
/// Uses optimistic concurrency (`WHERE user_id = :id AND revision = :known`)
/// and never throws network exceptions to callers.
final class SupabaseCloudSaveRepository implements CloudSaveRepository {
  const SupabaseCloudSaveRepository(this._client);

  static const String tableName = 'game_saves';

  final SupabaseClient _client;

  @override
  Future<CloudFetchResult> fetchSave({required String userId}) async {
    try {
      final row = await _client
          .from(tableName)
          .select()
          .eq('user_id', userId)
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);
      if (row == null) {
        return const CloudFetchResult(success: true);
      }
      return CloudFetchResult(
        success: true,
        record: CloudSaveRecord.fromRow(row),
      );
    } on TimeoutException catch (e) {
      developer.log(
        'Cloud save fetch timed out.',
        name: 'SupabaseCloudSaveRepository',
        error: e,
      );
      return const CloudFetchResult(
        success: false,
        isOffline: true,
        errorMessage: 'Request timed out.',
      );
    } on SocketException catch (e) {
      developer.log(
        'Cloud save fetch offline.',
        name: 'SupabaseCloudSaveRepository',
        error: e,
      );
      return const CloudFetchResult(
        success: false,
        isOffline: true,
        errorMessage: 'No internet connection.',
      );
    } on PostgrestException catch (e) {
      developer.log(
        'Cloud save fetch failed (${e.code}): ${e.message}',
        name: 'SupabaseCloudSaveRepository',
        error: e,
      );
      return CloudFetchResult(success: false, errorMessage: e.message);
    } catch (e, st) {
      developer.log(
        'Unexpected error fetching cloud save.',
        name: 'SupabaseCloudSaveRepository',
        error: e,
        stackTrace: st,
      );
      return const CloudFetchResult(
        success: false,
        errorMessage: 'Unable to reach cloud save service.',
      );
    }
  }

  @override
  Future<CloudPushResult> pushSave({
    required CloudSaveRecord record,
    required int? expectedRevision,
  }) async {
    if (_client.auth.currentSession == null) {
      return const CloudPushResult(
        status: CloudPushStatus.unauthorized,
        errorMessage: 'Not signed in.',
      );
    }

    try {
      if (expectedRevision == null) {
        final insertPayload = <String, dynamic>{
          'user_id': record.userId,
          'save': record.saveJson,
          'schema_version': record.schemaVersion,
          'revision': 0,
          'franchise_count': record.franchiseCount,
          'lifetime_score': record.lifetimeScore,
          'is_pro_claimed': record.isProClaimed,
        };
        final inserted = await _client
            .from(tableName)
            .insert(insertPayload)
            .select()
            .single()
            .timeout(SupabaseConfig.requestTimeout);
        return CloudPushResult(
          status: CloudPushStatus.success,
          record: CloudSaveRecord.fromRow(inserted),
        );
      }

      final updatePayload = <String, dynamic>{
        'save': record.saveJson,
        'schema_version': record.schemaVersion,
        'revision': expectedRevision + 1,
        'franchise_count': record.franchiseCount,
        'lifetime_score': record.lifetimeScore,
        'is_pro_claimed': record.isProClaimed,
      };
      final updated = await _client
          .from(tableName)
          .update(updatePayload)
          .eq('user_id', record.userId)
          .eq('revision', expectedRevision)
          .select()
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (updated == null) {
        final latest = await fetchSave(userId: record.userId);
        return CloudPushResult(
          status: CloudPushStatus.conflict,
          record: latest.record,
        );
      }

      return CloudPushResult(
        status: CloudPushStatus.success,
        record: CloudSaveRecord.fromRow(updated),
      );
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        final latest = await fetchSave(userId: record.userId);
        return CloudPushResult(
          status: CloudPushStatus.conflict,
          record: latest.record,
        );
      }
      if (e.code == '42501' || e.code == 'PGRST301') {
        return CloudPushResult(
          status: CloudPushStatus.unauthorized,
          errorMessage: e.message,
        );
      }
      developer.log(
        'Cloud save push failed (${e.code}): ${e.message}',
        name: 'SupabaseCloudSaveRepository',
        error: e,
      );
      return CloudPushResult(
        status: CloudPushStatus.error,
        errorMessage: e.message,
      );
    } on TimeoutException {
      return const CloudPushResult(
        status: CloudPushStatus.offline,
        errorMessage: 'Request timed out.',
      );
    } on SocketException {
      return const CloudPushResult(
        status: CloudPushStatus.offline,
        errorMessage: 'No internet connection.',
      );
    } catch (e, st) {
      developer.log(
        'Unexpected error pushing cloud save.',
        name: 'SupabaseCloudSaveRepository',
        error: e,
        stackTrace: st,
      );
      return const CloudPushResult(
        status: CloudPushStatus.error,
        errorMessage: 'Unable to sync save right now.',
      );
    }
  }
}
