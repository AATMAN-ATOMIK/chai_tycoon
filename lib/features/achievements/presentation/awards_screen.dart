import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_scaffold_card.dart';

/// Placeholder Awards (achievements) tab screen.
class AwardsScreen extends StatelessWidget {
  const AwardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScaffoldCard(
      title: 'Awards',
      subtitle: '10 milestone achievements with coin rewards.',
      icon: Icons.emoji_events_rounded,
    );
  }
}
