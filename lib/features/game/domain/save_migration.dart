import 'game_state.dart';

/// Migrates persisted JSON maps across schema versions.
abstract final class SaveMigration {
  static Map<String, dynamic> migrate(Map<String, dynamic> rawJson) {
    final copy = Map<String, dynamic>.from(rawJson);
    final version = (copy['schemaVersion'] as num?)?.toInt() ?? 0;

    if (version < 1) {
      copy['schemaVersion'] = 1;
    }

    if (version < 2) {
      final rawLevels = copy['upgradeLevels'];
      var levelsSum = 0;
      if (rawLevels is Map) {
        for (final entry in rawLevels.entries) {
          if (entry.value is num) {
            levelsSum += (entry.value as num).toInt();
          }
        }
      }
      copy.putIfAbsent('totalUpgradesBought', () => levelsSum);
      copy.putIfAbsent(
        'totalCoinsForPrestige',
        () => copy['totalCoinsEarnedAllTime'] ?? 0.0,
      );
      copy['schemaVersion'] = 2;
    }

    copy['schemaVersion'] = GameState.currentSchemaVersion;
    return copy;
  }
}
