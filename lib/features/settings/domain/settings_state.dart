/// User preferences stored separately from gameplay save state.
final class SettingsState {
  const SettingsState({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.notificationsEnabled = true,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool notificationsEnabled;

  SettingsState copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? notificationsEnabled,
  }) {
    return SettingsState(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
