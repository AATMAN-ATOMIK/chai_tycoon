import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/placeholder_scaffold_card.dart';
import '../../game/presentation/combo_provider.dart';
import '../../game/presentation/game_controller.dart';

/// Placeholder Stall tab demonstrating tap + isolated combo readouts.
class StallScreen extends ConsumerWidget {
  const StallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final combo = ref.watch(comboProvider);
    return PlaceholderScaffoldCard(
      title: 'Chai Stall',
      subtitle: 'Mumbai → London → New York\nCombo: $combo/10',
      icon: Icons.storefront_rounded,
      actions: [
        GestureDetector(
          onTapDown: (_) => ref.read(gameControllerProvider.notifier).tap(),
          child: const RepaintBoundary(
            child: Chip(
              avatar: Icon(Icons.local_cafe, color: AppColors.deepBrown),
              label: Text('Tap to Brew (+Coins)'),
              backgroundColor: AppColors.coinGold,
            ),
          ),
        ),
      ],
    );
  }
}
