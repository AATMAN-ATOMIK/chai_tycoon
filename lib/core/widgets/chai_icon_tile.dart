import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Rounded square tinted icon container used in Upgrade, Perk, and Shop cards.
class ChaiIconTile extends StatelessWidget {
  const ChaiIconTile({
    required this.child,
    this.size = 54,
    this.borderRadius = 12,
    this.backgroundColor = AppColors.peachTile,
    super.key,
  });

  final Widget child;
  final double size;
  final double borderRadius;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

@ChaiPreview(name: 'Icon Tiles', group: 'Cards')
Widget chaiIconTilePreview() => const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChaiIconTile(
          backgroundColor: AppColors.peachTile,
          child: Icon(Icons.local_fire_department_rounded,
              color: AppColors.deepBrown, size: 30),
        ),
        SizedBox(width: 10),
        ChaiIconTile(
          backgroundColor: Color(0xFFDFF0E3),
          child: Icon(Icons.person_rounded,
              color: AppColors.deepBrown, size: 30),
        ),
        SizedBox(width: 10),
        ChaiIconTile(
          backgroundColor: AppColors.purpleLight,
          child: Icon(Icons.bolt_rounded, color: AppColors.purpleText, size: 30),
        ),
      ],
    );
