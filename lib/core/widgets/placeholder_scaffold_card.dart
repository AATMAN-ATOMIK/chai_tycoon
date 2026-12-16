import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Temporary placeholder card for scaffolded feature screens.
class PlaceholderScaffoldCard extends StatelessWidget {
  const PlaceholderScaffoldCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.actions = const <Widget>[],
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 48, color: AppColors.chaiBrown),
                const SizedBox(height: 12),
                Text(title, style: textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
