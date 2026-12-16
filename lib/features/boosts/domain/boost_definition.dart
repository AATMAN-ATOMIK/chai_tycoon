/// Boost & monetization product metadata.
enum BoostKind {
  adDoubleIncome,
  instantCash,
  proPack,
}

final class BoostDefinition {
  const BoostDefinition({
    required this.kind,
    required this.title,
    required this.description,
  });

  final BoostKind kind;
  final String title;
  final String description;
}

abstract final class BoostCatalog {
  static const List<BoostDefinition> all = [
    BoostDefinition(
      kind: BoostKind.adDoubleIncome,
      title: '2x Rush Hour',
      description: 'Watch a short ad for 2x income for 10 minutes.',
    ),
    BoostDefinition(
      kind: BoostKind.instantCash,
      title: 'Instant Cash',
      description: 'Watch a short ad to claim 1 hour of current CPS.',
    ),
    BoostDefinition(
      kind: BoostKind.proPack,
      title: 'Chai Empire Pro',
      description: 'Remove all ads and unlock a permanent 2x multiplier.',
    ),
  ];
}
