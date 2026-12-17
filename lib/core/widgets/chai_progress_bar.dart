import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Rounded horizontal progress bar used in Franchise unlock progress and locked Awards.
class ChaiProgressBar extends StatelessWidget {
  const ChaiProgressBar({
    required this.progress,
    this.height = 10,
    this.trackColor = AppColors.tan,
    this.fillColor = AppColors.green,
    this.borderColor = AppColors.softBorder,
    this.leadingLabel,
    this.trailingLabel,
    super.key,
  });

  /// Normalized value clamped between 0.0 and 1.0.
  final double progress;
  final double height;
  final Color trackColor;
  final Color fillColor;
  final Color borderColor;
  final String? leadingLabel;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final clamped = progress.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadingLabel != null || trailingLabel != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (leadingLabel != null)
                Flexible(
                  child: Text(
                    leadingLabel!,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.chaiBrown,
                    ),
                  ),
                ),
              if (trailingLabel != null)
                Text(
                  trailingLabel!,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.positiveGreen,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Container(
          height: height,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: clamped,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

@ChaiPreview(name: 'Progress Bars', group: 'Indicators')
Widget chaiProgressBarPreview() => const SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChaiProgressBar(
            progress: 0.70,
            leadingLabel: 'Reach 50M coins to unlock next franchise',
            trailingLabel: '70%',
          ),
          SizedBox(height: 16),
          ChaiProgressBar(
            progress: 0.64,
            fillColor: Color(0xFFB5A592),
            trackColor: AppColors.disabledBg,
            borderColor: AppColors.disabledBorder,
          ),
        ],
      ),
    );
