import 'package:material_ui/material_ui.dart';

/// Opens the Settings overlay via [showDialog].
Future<void> showSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Settings'),
        content: const Text(
          'Sound, haptics, and offline reminder settings will live here.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
