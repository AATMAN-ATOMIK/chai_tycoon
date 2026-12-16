/// Milestones representing the stall's expansion from street cart to global chain.
final class StallLocation {
  const StallLocation({
    required this.index,
    required this.city,
    required this.title,
    required this.unlockCoinsAllTime,
  });

  final int index;
  final String city;
  final String title;
  final double unlockCoinsAllTime;
}

abstract final class StallLocations {
  static const List<StallLocation> all = [
    StallLocation(
      index: 0,
      city: 'Mumbai',
      title: 'Dadar Street Stall',
      unlockCoinsAllTime: 0,
    ),
    StallLocation(
      index: 1,
      city: 'London',
      title: 'Soho Chai Bar',
      unlockCoinsAllTime: 1e6,
    ),
    StallLocation(
      index: 2,
      city: 'New York',
      title: 'Midtown Chai Flagship',
      unlockCoinsAllTime: 1e9,
    ),
  ];

  static int computeHighestIndex(double totalCoinsEarnedAllTime) {
    var highest = 0;
    for (final loc in all) {
      if (totalCoinsEarnedAllTime >= loc.unlockCoinsAllTime) {
        highest = loc.index;
      }
    }
    return highest;
  }
}
