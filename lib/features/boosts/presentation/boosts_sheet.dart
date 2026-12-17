import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../game/presentation/game_controller.dart';
import '../../game/presentation/game_providers.dart';

/// Opens the Boosts & Shop bottom sheet via [showModalBottomSheet].
Future<void> showBoostsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const BoostsSheet(),
  );
}

/// Placeholder Boosts & Shop bottom sheet.
class BoostsSheet extends ConsumerWidget {
  const BoostsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remaining = ref.watch(boostRemainingProvider);
    final isPro = ref.watch(gameControllerProvider.select((s) => s.isPro));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Boosts & Shop',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            remaining > Duration.zero
                ? '2x Boost Active: ${DurationFormatter.formatCountdown(remaining)}'
                : 'Watch a rewarded ad for 2x income (10m) or Instant Cash (1h CPS).',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () =>
                ref.read(gameControllerProvider.notifier).activateAdBoost(),
            icon: const Icon(Icons.bolt_rounded),
            label: const Text('2x Rush Hour (10m)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: isPro
                ? null
                : () => ref.read(gameControllerProvider.notifier).purchasePro(),
            icon: const Icon(Icons.workspace_premium_rounded),
            label: Text(
              isPro ? 'Pro Unlocked (2x + No Ads)' : 'Go Pro (2x + No Ads)',
            ),
          ),
        ],
      ),
    );
  }
}
