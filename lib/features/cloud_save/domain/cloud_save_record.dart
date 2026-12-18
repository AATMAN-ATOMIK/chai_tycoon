import 'package:chai_tycoon/features/game/domain/game_state.dart';

/// Snapshot stored in the `game_saves` table.
final class CloudSaveRecord {
  const CloudSaveRecord({
    required this.userId,
    required this.saveJson,
    required this.schemaVersion,
    required this.revision,
    required this.franchiseCount,
    required this.lifetimeScore,
    required this.isProClaimed,
    this.updatedAt,
  });

  final String userId;
  final Map<String, dynamic> saveJson;
  final int schemaVersion;
  final int revision;
  final int franchiseCount;
  final int lifetimeScore;
  final bool isProClaimed;
  final DateTime? updatedAt;

  /// Parses the JSON save payload into a [GameState] WITHOUT trusting cloud `isPro`.
  ///
  /// The caller must supply the store-verified [verifiedIsPro] flag.
  GameState toGameState({
    required DateTime fallbackNow,
    required bool verifiedIsPro,
  }) {
    final parsed = GameState.fromJson(saveJson, fallbackNow: fallbackNow);
    return parsed.copyWith(isPro: verifiedIsPro);
  }

  factory CloudSaveRecord.fromRow(Map<String, dynamic> row) {
    final rawSave = row['save'];
    final saveMap = rawSave is Map
        ? Map<String, dynamic>.from(rawSave)
        : <String, dynamic>{};
    final rawUpdated = row['updated_at'];
    final parsedUpdated = rawUpdated is String
        ? DateTime.tryParse(rawUpdated)?.toUtc()
        : null;

    return CloudSaveRecord(
      userId: row['user_id'] is String ? row['user_id'] as String : '',
      saveJson: saveMap,
      schemaVersion: _toInt(row['schema_version'], fallback: 1),
      revision: _toInt(row['revision'], fallback: 0),
      franchiseCount: _toInt(row['franchise_count'], fallback: 0),
      lifetimeScore: _toInt(row['lifetime_score'], fallback: 0),
      isProClaimed: row['is_pro_claimed'] is bool
          ? row['is_pro_claimed'] as bool
          : false,
      updatedAt: parsedUpdated,
    );
  }

  static int _toInt(Object? raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num && raw.toDouble().isFinite) return raw.truncate();
    return fallback;
  }
}
