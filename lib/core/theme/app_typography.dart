import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography roles using Baloo 2 for display/numbers and Inter for body copy.
abstract final class AppTypography {
  static const String displayFontFamily = 'Baloo 2';
  static const String bodyFontFamily = 'Inter';

  static TextTheme get textTheme => const TextTheme(
        displayLarge: TextStyle(
          fontFamily: displayFontFamily,
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: AppColors.deepBrown,
        ),
        displayMedium: TextStyle(
          fontFamily: displayFontFamily,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.deepBrown,
        ),
        headlineMedium: TextStyle(
          fontFamily: displayFontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.deepBrown,
        ),
        titleLarge: TextStyle(
          fontFamily: displayFontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.deepBrown,
        ),
        titleMedium: TextStyle(
          fontFamily: bodyFontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.deepBrown,
        ),
        bodyLarge: TextStyle(
          fontFamily: bodyFontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.deepBrown,
        ),
        bodyMedium: TextStyle(
          fontFamily: bodyFontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.chaiBrown,
        ),
        labelLarge: TextStyle(
          fontFamily: bodyFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.deepBrown,
        ),
        labelSmall: TextStyle(
          fontFamily: bodyFontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.chaiBrown,
        ),
      );
}
