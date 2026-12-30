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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'soundEnabled': soundEnabled,
      'hapticsEnabled': hapticsEnabled,
      'notificationsEnabled': notificationsEnabled,
    };
  }

  factory SettingsState.fromJson(Map<String, dynamic> json) {
    return SettingsState(
      soundEnabled: json['soundEnabled'] is bool
          ? json['soundEnabled'] as bool
          : true,
      hapticsEnabled: json['hapticsEnabled'] is bool
          ? json['hapticsEnabled'] as bool
          : true,
      notificationsEnabled: json['notificationsEnabled'] is bool
          ? json['notificationsEnabled'] as bool
          : true,
    );
  }
}
