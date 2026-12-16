/// Metric tracked for achievement progress.
enum AchievementMetric {
  totalTaps,
  totalCoinsEarnedAllTime,
  totalUpgradesBought,
  franchiseCount,
  highestStallIndex,
}

/// Immutable data-driven achievement definition with coin-only reward.
final class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.metric,
    required this.target,
    required this.rewardCoins,
  });

  final String id;
  final String title;
  final String description;
  final AchievementMetric metric;
  final double target;
  final double rewardCoins;
}
