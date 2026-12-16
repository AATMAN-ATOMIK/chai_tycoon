import 'package:material_ui/material_ui.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../game/domain/offline_calculator.dart';

/// Displays offline earnings via [showDialog] when away > 60 seconds.
Future<void> showWelcomeBackDialog(
  BuildContext context,
  OfflineEarningsResult result,
) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Welcome Back!'),
        content: Text(
          'Your stall brewed for ${DurationFormatter.formatElapsed(result.cappedDuration)} '
          'and earned ${NumberFormatter.format(result.earnedCoins)} coins.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Collect'),
          ),
        ],
      );
    },
  );
}
