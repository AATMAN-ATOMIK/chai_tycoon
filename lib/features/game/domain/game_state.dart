/// Immutable persisted snapshot of all gameplay progress.
///
/// Transient UI state such as tap combo lives outside [GameState] so rapid
/// taps and decay never trigger full state emissions or unnecessary rebuilds.
final class GameState {
  GameState({
    required this.schemaVersion,
    required this.coins,
    required this.totalTaps,
    required this.totalCoinsThisRun,
    required this.totalCoinsEarnedAllTime,
    required Map<String, int> upgradeLevels,
    required this.unspentFranchisePoints,
    required this.spentFranchisePoints,
    required Map<String, int> franchisePerkLevels,
    required this.franchiseCount,
    required this.highestStallIndex,
    required this.isPro,
    required this.boostExpiresAt,
    required Set<String> claimedAchievementIds,
    required DateTime lastSavedAt,
  })  : upgradeLevels = Map<String, int>.unmodifiable(upgradeLevels),
        franchisePerkLevels =
            Map<String, int>.unmodifiable(franchisePerkLevels),
        claimedAchievementIds =
            Set<String>.unmodifiable(claimedAchievementIds),
        lastSavedAt = lastSavedAt.toUtc();

  factory GameState.initial({required DateTime now}) {
    return GameState(
      schemaVersion: currentSchemaVersion,
      coins: 0,
      totalTaps: 0,
      totalCoinsThisRun: 0,
      totalCoinsEarnedAllTime: 0,
      upgradeLevels: const <String, int>{},
      unspentFranchisePoints: 0,
      spentFranchisePoints: 0,
      franchisePerkLevels: const <String, int>{},
      franchiseCount: 0,
      highestStallIndex: 0,
      isPro: false,
      boostExpiresAt: null,
      claimedAchievementIds: const <String>{},
      lastSavedAt: now.toUtc(),
    );
  }

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final double coins;
  final int totalTaps;
  final double totalCoinsThisRun;
  final double totalCoinsEarnedAllTime;
  final Map<String, int> upgradeLevels;
  final int unspentFranchisePoints;
  final int spentFranchisePoints;
  final Map<String, int> franchisePerkLevels;
  final int franchiseCount;
  final int highestStallIndex;
  final bool isPro;
  final DateTime? boostExpiresAt;
  final Set<String> claimedAchievementIds;
  final DateTime lastSavedAt;

  /// Total franchise points (spent + unspent) driving the permanent multiplier.
  int get totalFranchisePoints => unspentFranchisePoints + spentFranchisePoints;

  int upgradeLevel(String id) => upgradeLevels[id] ?? 0;

  int perkLevel(String id) => franchisePerkLevels[id] ?? 0;

  GameState copyWith({
    int? schemaVersion,
    double? coins,
    int? totalTaps,
    double? totalCoinsThisRun,
    double? totalCoinsEarnedAllTime,
    Map<String, int>? upgradeLevels,
    int? unspentFranchisePoints,
    int? spentFranchisePoints,
    Map<String, int>? franchisePerkLevels,
    int? franchiseCount,
    int? highestStallIndex,
    bool? isPro,
    DateTime? boostExpiresAt,
    bool clearBoostExpiresAt = false,
    Set<String>? claimedAchievementIds,
    DateTime? lastSavedAt,
  }) {
    return GameState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      coins: coins ?? this.coins,
      totalTaps: totalTaps ?? this.totalTaps,
      totalCoinsThisRun: totalCoinsThisRun ?? this.totalCoinsThisRun,
      totalCoinsEarnedAllTime:
          totalCoinsEarnedAllTime ?? this.totalCoinsEarnedAllTime,
      upgradeLevels: upgradeLevels ?? this.upgradeLevels,
      unspentFranchisePoints:
          unspentFranchisePoints ?? this.unspentFranchisePoints,
      spentFranchisePoints: spentFranchisePoints ?? this.spentFranchisePoints,
      franchisePerkLevels: franchisePerkLevels ?? this.franchisePerkLevels,
      franchiseCount: franchiseCount ?? this.franchiseCount,
      highestStallIndex: highestStallIndex ?? this.highestStallIndex,
      isPro: isPro ?? this.isPro,
      boostExpiresAt:
          clearBoostExpiresAt ? null : (boostExpiresAt ?? this.boostExpiresAt),
      claimedAchievementIds:
          claimedAchievementIds ?? this.claimedAchievementIds,
      lastSavedAt: lastSavedAt ?? this.lastSavedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'coins': coins,
      'totalTaps': totalTaps,
      'totalCoinsThisRun': totalCoinsThisRun,
      'totalCoinsEarnedAllTime': totalCoinsEarnedAllTime,
      'upgradeLevels': upgradeLevels,
      'unspentFranchisePoints': unspentFranchisePoints,
      'spentFranchisePoints': spentFranchisePoints,
      'franchisePerkLevels': franchisePerkLevels,
      'franchiseCount': franchiseCount,
      'highestStallIndex': highestStallIndex,
      'isPro': isPro,
      'boostExpiresAtMs': boostExpiresAt?.toUtc().millisecondsSinceEpoch,
      'claimedAchievementIds': claimedAchievementIds.toList()..sort(),
      'lastSavedAtMs': lastSavedAt.toUtc().millisecondsSinceEpoch,
    };
  }

  factory GameState.fromJson(
    Map<String, dynamic> json, {
    required DateTime fallbackNow,
  }) {
    final boostMs = (json['boostExpiresAtMs'] as num?)?.toInt();
    final savedMs = (json['lastSavedAtMs'] as num?)?.toInt();

    return GameState(
      schemaVersion:
          (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      coins: _toDouble(json['coins']),
      totalTaps: (json['totalTaps'] as num?)?.toInt() ?? 0,
      totalCoinsThisRun: _toDouble(json['totalCoinsThisRun']),
      totalCoinsEarnedAllTime: _toDouble(json['totalCoinsEarnedAllTime']),
      upgradeLevels: _parseIntMap(json['upgradeLevels']),
      unspentFranchisePoints:
          (json['unspentFranchisePoints'] as num?)?.toInt() ?? 0,
      spentFranchisePoints:
          (json['spentFranchisePoints'] as num?)?.toInt() ?? 0,
      franchisePerkLevels: _parseIntMap(json['franchisePerkLevels']),
      franchiseCount: (json['franchiseCount'] as num?)?.toInt() ?? 0,
      highestStallIndex: (json['highestStallIndex'] as num?)?.toInt() ?? 0,
      isPro: json['isPro'] as bool? ?? false,
      boostExpiresAt: boostMs != null
          ? DateTime.fromMillisecondsSinceEpoch(boostMs, isUtc: true)
          : null,
      claimedAchievementIds: _parseStringSet(json['claimedAchievementIds']),
      lastSavedAt: savedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(savedMs, isUtc: true)
          : fallbackNow.toUtc(),
    );
  }

  static double _toDouble(Object? raw) => (raw as num?)?.toDouble() ?? 0.0;

  static Map<String, int> _parseIntMap(Object? raw) {
    if (raw is! Map) return const <String, int>{};
    return <String, int>{
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is num)
          entry.key as String: (entry.value as num).toInt(),
    };
  }

  static Set<String> _parseStringSet(Object? raw) {
    if (raw is! List) return const <String>{};
    return <String>{
      for (final item in raw)
        if (item is String) item,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameState &&
        other.schemaVersion == schemaVersion &&
        other.coins == coins &&
        other.totalTaps == totalTaps &&
        other.totalCoinsThisRun == totalCoinsThisRun &&
        other.totalCoinsEarnedAllTime == totalCoinsEarnedAllTime &&
        _mapEquals(other.upgradeLevels, upgradeLevels) &&
        other.unspentFranchisePoints == unspentFranchisePoints &&
        other.spentFranchisePoints == spentFranchisePoints &&
        _mapEquals(other.franchisePerkLevels, franchisePerkLevels) &&
        other.franchiseCount == franchiseCount &&
        other.highestStallIndex == highestStallIndex &&
        other.isPro == isPro &&
        other.boostExpiresAt?.millisecondsSinceEpoch ==
            boostExpiresAt?.millisecondsSinceEpoch &&
        _setEquals(other.claimedAchievementIds, claimedAchievementIds) &&
        other.lastSavedAt.millisecondsSinceEpoch ==
            lastSavedAt.millisecondsSinceEpoch;
  }

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        coins,
        totalTaps,
        totalCoinsThisRun,
        totalCoinsEarnedAllTime,
        Object.hashAllUnordered(
          upgradeLevels.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        unspentFranchisePoints,
        spentFranchisePoints,
        Object.hashAllUnordered(
          franchisePerkLevels.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        franchiseCount,
        highestStallIndex,
        isPro,
        boostExpiresAt?.millisecondsSinceEpoch,
        Object.hashAllUnordered(claimedAchievementIds),
        lastSavedAt.millisecondsSinceEpoch,
      );

  static bool _mapEquals(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  static bool _setEquals(Set<String> a, Set<String> b) {
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }
}
