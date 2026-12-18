import 'dart:math' as math;

import '../../../core/constants/app_constants.dart';

/// Immutable persisted snapshot of all gameplay progress.
///
/// Transient UI state such as tap combo lives outside [GameState] so rapid
/// taps and decay never trigger full state emissions or unnecessary rebuilds.
final class GameState {
  GameState({
    required this.schemaVersion,
    required double coins,
    required int totalTaps,
    required double totalCoinsThisRun,
    required double totalCoinsEarnedAllTime,
    double totalCoinsForPrestige = 0.0,
    required Map<String, int> upgradeLevels,
    int totalUpgradesBought = 0,
    required int unspentFranchisePoints,
    required int spentFranchisePoints,
    required Map<String, int> franchisePerkLevels,
    required int franchiseCount,
    required int highestStallIndex,
    required this.isPro,
    DateTime? boostExpiresAt,
    DateTime? instantCashAvailableAt,
    required Set<String> claimedAchievementIds,
    required DateTime lastSavedAt,
  }) : coins = _sanitizeDouble(coins),
       totalTaps = math.max(0, totalTaps),
       totalCoinsThisRun = _sanitizeDouble(totalCoinsThisRun),
       totalCoinsEarnedAllTime = _sanitizeDouble(totalCoinsEarnedAllTime),
       totalCoinsForPrestige = _sanitizeDouble(totalCoinsForPrestige),
       upgradeLevels = Map<String, int>.unmodifiable(upgradeLevels),
       totalUpgradesBought = math.max(0, totalUpgradesBought),
       unspentFranchisePoints = math.max(0, unspentFranchisePoints),
       spentFranchisePoints = math.max(0, spentFranchisePoints),
       franchisePerkLevels = Map<String, int>.unmodifiable(franchisePerkLevels),
       franchiseCount = math.max(0, franchiseCount),
       highestStallIndex = math.max(0, highestStallIndex),
       claimedAchievementIds = Set<String>.unmodifiable(claimedAchievementIds),
       boostExpiresAt = boostExpiresAt?.toUtc(),
       instantCashAvailableAt = instantCashAvailableAt?.toUtc(),
       lastSavedAt = lastSavedAt.toUtc();

  const GameState._raw({
    required this.schemaVersion,
    required this.coins,
    required this.totalTaps,
    required this.totalCoinsThisRun,
    required this.totalCoinsEarnedAllTime,
    required this.totalCoinsForPrestige,
    required this.upgradeLevels,
    required this.totalUpgradesBought,
    required this.unspentFranchisePoints,
    required this.spentFranchisePoints,
    required this.franchisePerkLevels,
    required this.franchiseCount,
    required this.highestStallIndex,
    required this.isPro,
    required this.boostExpiresAt,
    required this.instantCashAvailableAt,
    required this.claimedAchievementIds,
    required this.lastSavedAt,
  });

  factory GameState.initial({required DateTime now}) {
    return GameState._raw(
      schemaVersion: currentSchemaVersion,
      coins: 0,
      totalTaps: 0,
      totalCoinsThisRun: 0,
      totalCoinsEarnedAllTime: 0,
      totalCoinsForPrestige: 0,
      upgradeLevels: const <String, int>{},
      totalUpgradesBought: 0,
      unspentFranchisePoints: 0,
      spentFranchisePoints: 0,
      franchisePerkLevels: const <String, int>{},
      franchiseCount: 0,
      highestStallIndex: 0,
      isPro: false,
      boostExpiresAt: null,
      instantCashAvailableAt: null,
      claimedAchievementIds: const <String>{},
      lastSavedAt: now.toUtc(),
    );
  }

  static const int currentSchemaVersion = 2;

  final int schemaVersion;
  final double coins;
  final int totalTaps;
  final double totalCoinsThisRun;
  final double totalCoinsEarnedAllTime;

  /// Cumulative coins earned from passive ticks, manual taps, and natural
  /// offline earnings (excludes ad rewards and achievement bonuses).
  final double totalCoinsForPrestige;
  final Map<String, int> upgradeLevels;

  /// Lifetime count of upgrade levels purchased across all franchise runs.
  final int totalUpgradesBought;
  final int unspentFranchisePoints;
  final int spentFranchisePoints;
  final Map<String, int> franchisePerkLevels;
  final int franchiseCount;
  final int highestStallIndex;
  final bool isPro;
  final DateTime? boostExpiresAt;
  final DateTime? instantCashAvailableAt;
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
    double? totalCoinsForPrestige,
    Map<String, int>? upgradeLevels,
    int? totalUpgradesBought,
    int? unspentFranchisePoints,
    int? spentFranchisePoints,
    Map<String, int>? franchisePerkLevels,
    int? franchiseCount,
    int? highestStallIndex,
    bool? isPro,
    DateTime? boostExpiresAt,
    bool clearBoostExpiresAt = false,
    DateTime? instantCashAvailableAt,
    bool clearInstantCashAvailableAt = false,
    Set<String>? claimedAchievementIds,
    DateTime? lastSavedAt,
  }) {
    return GameState._raw(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      coins: coins != null ? _sanitizeDouble(coins) : this.coins,
      totalTaps: totalTaps != null ? math.max(0, totalTaps) : this.totalTaps,
      totalCoinsThisRun: totalCoinsThisRun != null
          ? _sanitizeDouble(totalCoinsThisRun)
          : this.totalCoinsThisRun,
      totalCoinsEarnedAllTime: totalCoinsEarnedAllTime != null
          ? _sanitizeDouble(totalCoinsEarnedAllTime)
          : this.totalCoinsEarnedAllTime,
      totalCoinsForPrestige: totalCoinsForPrestige != null
          ? _sanitizeDouble(totalCoinsForPrestige)
          : this.totalCoinsForPrestige,
      upgradeLevels: upgradeLevels != null
          ? Map<String, int>.unmodifiable(upgradeLevels)
          : this.upgradeLevels,
      totalUpgradesBought: totalUpgradesBought != null
          ? math.max(0, totalUpgradesBought)
          : this.totalUpgradesBought,
      unspentFranchisePoints: unspentFranchisePoints != null
          ? math.max(0, unspentFranchisePoints)
          : this.unspentFranchisePoints,
      spentFranchisePoints: spentFranchisePoints != null
          ? math.max(0, spentFranchisePoints)
          : this.spentFranchisePoints,
      franchisePerkLevels: franchisePerkLevels != null
          ? Map<String, int>.unmodifiable(franchisePerkLevels)
          : this.franchisePerkLevels,
      franchiseCount: franchiseCount != null
          ? math.max(0, franchiseCount)
          : this.franchiseCount,
      highestStallIndex: highestStallIndex != null
          ? math.max(0, highestStallIndex)
          : this.highestStallIndex,
      isPro: isPro ?? this.isPro,
      boostExpiresAt: clearBoostExpiresAt
          ? null
          : (boostExpiresAt != null
                ? boostExpiresAt.toUtc()
                : this.boostExpiresAt),
      instantCashAvailableAt: clearInstantCashAvailableAt
          ? null
          : (instantCashAvailableAt != null
                ? instantCashAvailableAt.toUtc()
                : this.instantCashAvailableAt),
      claimedAchievementIds: claimedAchievementIds != null
          ? Set<String>.unmodifiable(claimedAchievementIds)
          : this.claimedAchievementIds,
      lastSavedAt: lastSavedAt != null ? lastSavedAt.toUtc() : this.lastSavedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      'coins': _sanitizeDouble(coins),
      'totalTaps': math.max(0, totalTaps),
      'totalCoinsThisRun': _sanitizeDouble(totalCoinsThisRun),
      'totalCoinsEarnedAllTime': _sanitizeDouble(totalCoinsEarnedAllTime),
      'totalCoinsForPrestige': _sanitizeDouble(totalCoinsForPrestige),
      'upgradeLevels': <String, int>{
        for (final entry in upgradeLevels.entries)
          if (entry.value >= 0) entry.key: entry.value,
      },
      'totalUpgradesBought': math.max(0, totalUpgradesBought),
      'unspentFranchisePoints': math.max(0, unspentFranchisePoints),
      'spentFranchisePoints': math.max(0, spentFranchisePoints),
      'franchisePerkLevels': <String, int>{
        for (final entry in franchisePerkLevels.entries)
          if (entry.value >= 0) entry.key: entry.value,
      },
      'franchiseCount': math.max(0, franchiseCount),
      'highestStallIndex': math.max(0, highestStallIndex),
      'isPro': isPro,
      'boostExpiresAtMs': boostExpiresAt?.toUtc().millisecondsSinceEpoch,
      'instantCashAvailableAtMs': instantCashAvailableAt
          ?.toUtc()
          .millisecondsSinceEpoch,
      'claimedAchievementIds': claimedAchievementIds.toList()..sort(),
      'lastSavedAtMs': lastSavedAt.toUtc().millisecondsSinceEpoch,
    };
  }

  factory GameState.fromJson(
    Map<String, dynamic> json, {
    required DateTime fallbackNow,
  }) {
    final rawVersion = _toInt(json['schemaVersion'], fallback: 1);
    final migratedVersion = rawVersion < currentSchemaVersion
        ? currentSchemaVersion
        : rawVersion;
    final upgradeLevels = _parseIntMap(json['upgradeLevels']);
    final totalCoinsEarnedAllTime = _toDouble(json['totalCoinsEarnedAllTime']);
    final rawPrestigeCoins = json['totalCoinsForPrestige'];
    final totalCoinsForPrestige = rawPrestigeCoins is num
        ? _toDouble(rawPrestigeCoins)
        : totalCoinsEarnedAllTime;
    final rawUpgradesBought = json['totalUpgradesBought'];
    final totalUpgradesBought = rawUpgradesBought is num
        ? math.max(0, _toInt(rawUpgradesBought))
        : upgradeLevels.values.fold<int>(0, (sum, level) => sum + level);

    return GameState(
      schemaVersion: migratedVersion,
      coins: _toDouble(json['coins']),
      totalTaps: math.max(0, _toInt(json['totalTaps'])),
      totalCoinsThisRun: _toDouble(json['totalCoinsThisRun']),
      totalCoinsEarnedAllTime: totalCoinsEarnedAllTime,
      totalCoinsForPrestige: totalCoinsForPrestige,
      upgradeLevels: upgradeLevels,
      totalUpgradesBought: totalUpgradesBought,
      unspentFranchisePoints: math.max(
        0,
        _toInt(json['unspentFranchisePoints']),
      ),
      spentFranchisePoints: math.max(0, _toInt(json['spentFranchisePoints'])),
      franchisePerkLevels: _parseIntMap(json['franchisePerkLevels']),
      franchiseCount: math.max(0, _toInt(json['franchiseCount'])),
      highestStallIndex: math.max(0, _toInt(json['highestStallIndex'])),
      isPro: json['isPro'] is bool ? json['isPro'] as bool : false,
      boostExpiresAt: _toTimestamp(json['boostExpiresAtMs']),
      instantCashAvailableAt: _toTimestamp(json['instantCashAvailableAtMs']),
      claimedAchievementIds: _parseStringSet(json['claimedAchievementIds']),
      lastSavedAt: _toTimestamp(json['lastSavedAtMs']) ?? fallbackNow.toUtc(),
    );
  }

  static double _sanitizeDouble(double value) {
    if (!value.isFinite || value <= 0.0) return 0.0;
    if (value > AppConstants.maxCoins) return AppConstants.maxCoins;
    return value;
  }

  static double _toDouble(Object? raw) {
    if (raw is! num) return 0.0;
    return _sanitizeDouble(raw.toDouble());
  }

  static int _toInt(Object? raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) {
      final d = raw.toDouble();
      if (!d.isFinite) return fallback;
      return d.truncate();
    }
    return fallback;
  }

  static DateTime? _toTimestamp(Object? raw) {
    if (raw is! num) return null;
    final d = raw.toDouble();
    if (!d.isFinite) return null;
    final ms = d.truncate();
    if (ms < -8640000000000000 || ms > 8640000000000000) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  static Map<String, int> _parseIntMap(Object? raw) {
    if (raw is! Map) return const <String, int>{};
    return <String, int>{
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is num)
          entry.key as String: math.max(0, _toInt(entry.value)),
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
        other.totalCoinsForPrestige == totalCoinsForPrestige &&
        _mapEquals(other.upgradeLevels, upgradeLevels) &&
        other.totalUpgradesBought == totalUpgradesBought &&
        other.unspentFranchisePoints == unspentFranchisePoints &&
        other.spentFranchisePoints == spentFranchisePoints &&
        _mapEquals(other.franchisePerkLevels, franchisePerkLevels) &&
        other.franchiseCount == franchiseCount &&
        other.highestStallIndex == highestStallIndex &&
        other.isPro == isPro &&
        other.boostExpiresAt?.millisecondsSinceEpoch ==
            boostExpiresAt?.millisecondsSinceEpoch &&
        other.instantCashAvailableAt?.millisecondsSinceEpoch ==
            instantCashAvailableAt?.millisecondsSinceEpoch &&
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
    totalCoinsForPrestige,
    Object.hashAllUnordered(
      upgradeLevels.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    totalUpgradesBought,
    unspentFranchisePoints,
    spentFranchisePoints,
    Object.hashAllUnordered(
      franchisePerkLevels.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    franchiseCount,
    highestStallIndex,
    isPro,
    boostExpiresAt?.millisecondsSinceEpoch,
    instantCashAvailableAt?.millisecondsSinceEpoch,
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
