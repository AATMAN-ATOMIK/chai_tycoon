import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_scaffold_card.dart';

/// Placeholder Upgrades tab screen.
class UpgradesScreen extends StatelessWidget {
  const UpgradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScaffoldCard(
      title: 'Upgrades',
      subtitle: 'Stoves, helpers, delivery boys, carts, and neon signs.',
      icon: Icons.upgrade_rounded,
    );
  }
}
