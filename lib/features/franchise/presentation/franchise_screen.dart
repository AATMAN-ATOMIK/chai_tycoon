import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_scaffold_card.dart';

/// Placeholder Franchise (prestige) tab screen.
class FranchiseScreen extends StatelessWidget {
  const FranchiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScaffoldCard(
      title: 'Franchise',
      subtitle: 'Expand globally for permanent multiplier points & perks.',
      icon: Icons.public_rounded,
    );
  }
}
