import 'game_state.dart';

/// Migrates persisted JSON maps across schema versions.
abstract final class SaveMigration {
  static Map<String, dynamic> migrate(Map<String, dynamic> rawJson) {
    final copy = Map<String, dynamic>.from(rawJson);
    final version = (copy['schemaVersion'] as num?)?.toInt() ?? 0;

    // Future versioned migrations (v1 -> v2, etc.) plug in sequentially here.
    if (version < 1) {
      copy['schemaVersion'] = 1;
    }

    copy['schemaVersion'] = GameState.currentSchemaVersion;
    return copy;
  }
}
