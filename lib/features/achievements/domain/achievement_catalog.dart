import 'achievement_definition.dart';

/// Ten data-driven achievements with coin rewards.
abstract final class AchievementCatalog {
  static const List<AchievementDefinition> all = [
    AchievementDefinition(
      id: 'first_pour',
      title: 'First Cutting',
      description: 'Tap 25 times to brew your first rush.',
      metric: AchievementMetric.totalTaps,
      target: 25,
      rewardCoins: 50,
    ),
    AchievementDefinition(
      id: 'tap_master',
      title: 'Kettle Rhythm',
      description: 'Reach 500 lifetime taps.',
      metric: AchievementMetric.totalTaps,
      target: 500,
      rewardCoins: 500,
    ),
    AchievementDefinition(
      id: 'tap_legend',
      title: 'Chai Maestro',
      description: 'Reach 5,000 lifetime taps.',
      metric: AchievementMetric.totalTaps,
      target: 5000,
      rewardCoins: 10000,
    ),
    AchievementDefinition(
      id: 'first_thousand',
      title: 'Street Buzz',
      description: 'Earn 1,000 lifetime coins.',
      metric: AchievementMetric.totalCoinsEarnedAllTime,
      target: 1e3,
      rewardCoins: 200,
    ),
    AchievementDefinition(
      id: 'hundred_k',
      title: 'Corner Favorite',
      description: 'Earn 100K lifetime coins.',
      metric: AchievementMetric.totalCoinsEarnedAllTime,
      target: 1e5,
      rewardCoins: 15000,
    ),
    AchievementDefinition(
      id: 'first_million',
      title: 'Mumbai Legend',
      description: 'Earn 1M lifetime coins.',
      metric: AchievementMetric.totalCoinsEarnedAllTime,
      target: 1e6,
      rewardCoins: 100000,
    ),
    AchievementDefinition(
      id: 'first_billion',
      title: 'Global Chai',
      description: 'Earn 1B lifetime coins.',
      metric: AchievementMetric.totalCoinsEarnedAllTime,
      target: 1e9,
      rewardCoins: 50000000,
    ),
    AchievementDefinition(
      id: 'gear_up',
      title: 'Stall Tinkerer',
      description: 'Reach 25 total upgrade levels in one run.',
      metric: AchievementMetric.totalUpgradesBought,
      target: 25,
      rewardCoins: 2500,
    ),
    AchievementDefinition(
      id: 'first_franchise',
      title: 'Going International',
      description: 'Complete your first Franchise expansion.',
      metric: AchievementMetric.franchiseCount,
      target: 1,
      rewardCoins: 50000,
    ),
    AchievementDefinition(
      id: 'new_york_flagship',
      title: 'Chai Empire',
      description: 'Unlock the New York stall tier.',
      metric: AchievementMetric.highestStallIndex,
      target: 2,
      rewardCoins: 100000000,
    ),
  ];

  static final Map<String, AchievementDefinition> _byId = {
    for (final a in all) a.id: a,
  };

  static AchievementDefinition? byId(String id) => _byId[id];
}
