import 'dart:math' as math;

import 'game_state.dart';

/// Migrates persisted JSON maps across schema versions.
abstract final class SaveMigration {
  static Map<String, dynamic> migrate(Map<String, dynamic> rawJson) {
    final copy = Map<String, dynamic>.from(rawJson);
    final rawVersion = copy['schemaVersion'];
    final version = rawVersion is num && rawVersion.toDouble().isFinite
        ? rawVersion.toInt()
        : 0;

    if (version < 1) {
      copy['schemaVersion'] = 1;
    }

    if (version < 2) {
      final rawLevels = copy['upgradeLevels'];
      var levelsSum = 0;
      if (rawLevels is Map) {
        for (final entry in rawLevels.entries) {
          final value = entry.value;
          if (value is num && value.toDouble().isFinite) {
            levelsSum += math.max(0, value.toInt());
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
