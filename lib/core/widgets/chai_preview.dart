import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Custom [Preview] annotation applying [AppTheme.light] and Chai Empire's warm canvas.
final class ChaiPreview extends Preview {
  const ChaiPreview({
    super.name,
    super.group = 'Chai Empire',
    super.size,
  }) : super(
          theme: chaiPreviewTheme,
          wrapper: chaiPreviewWrapper,
        );
}

/// Public constant theme callback required by `@Preview`.
PreviewThemeData chaiPreviewTheme() => const _ChaiPreviewThemeData();

/// Public constant wrapper callback padding previews cleanly on the cream canvas.
Widget chaiPreviewWrapper(Widget child) {
  return ColoredBox(
    color: AppColors.cream,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

final class _ChaiPreviewThemeData extends PreviewThemeData {
  const _ChaiPreviewThemeData();

  @override
  Widget apply(BuildContext context, Widget child) {
    return Theme(
      data: AppTheme.light,
      child: DefaultTextStyle.merge(
        style: AppTheme.light.textTheme.bodyMedium,
        child: child,
      ),
    );
  }
}
