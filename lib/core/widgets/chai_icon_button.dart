import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Rounded square warm-ivory icon button (used for Settings gear and Sheet close).
class ChaiIconButton extends StatelessWidget {
  const ChaiIconButton({
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 40,
    this.backgroundColor = AppColors.ivoryCard,
    this.borderColor = AppColors.warmBorder,
    this.iconColor = AppColors.chaiBrown,
    this.iconSize = 22,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final Color backgroundColor;
  final Color borderColor;
  final Color iconColor;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: iconSize, color: iconColor),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

@ChaiPreview(name: 'Settings & Close Icon Buttons', group: 'HUD & Headers')
Widget chaiIconButtonPreview() => const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChaiIconButton(icon: Icons.settings_rounded, tooltip: 'Settings'),
        SizedBox(width: 12),
        ChaiIconButton(
          icon: Icons.close_rounded,
          backgroundColor: AppColors.tan,
          borderColor: AppColors.softBorder,
          size: 32,
          iconSize: 18,
          tooltip: 'Close',
        ),
      ],
    );
