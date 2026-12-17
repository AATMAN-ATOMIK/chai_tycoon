import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Visual style for [ChaiSegmentedControl].
enum ChaiSegmentedStyle {
  /// Full-width warm saffron tab selector (e.g. `Tap Power | Helpers | Stalls`).
  categoryTabs,

  /// Compact warm ivory toggle pill (e.g. `x1 | x10 | Max`).
  compactQuantity,
}

/// Reusable pill-shaped segmented selector matching Paper's Upgrade screen controls.
class ChaiSegmentedControl<T> extends StatelessWidget {
  const ChaiSegmentedControl({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.style = ChaiSegmentedStyle.categoryTabs,
    super.key,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final ChaiSegmentedStyle style;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isCategory = style == ChaiSegmentedStyle.categoryTabs;

    return Container(
      height: isCategory ? 40 : 32,
      padding: EdgeInsets.all(isCategory ? 4 : 3),
      decoration: BoxDecoration(
        color: AppColors.tan,
        borderRadius: BorderRadius.circular(isCategory ? 14 : 10),
        border: Border.all(
          color: AppColors.softBorder,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: isCategory ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final option in options)
            _buildSegment(
              context: context,
              textTheme: textTheme,
              option: option,
              isSelected: option.value == selected,
              isCategory: isCategory,
            ),
        ],
      ),
    );
  }

  Widget _buildSegment({
    required BuildContext context,
    required TextTheme textTheme,
    required ({T value, String label}) option,
    required bool isSelected,
    required bool isCategory,
  }) {
    final segment = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(option.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: isCategory
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isCategory
                  ? AppColors.saffronSelected
                  : AppColors.warmHighlight)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(isCategory ? 10 : 7),
          border: isSelected
              ? Border.all(
                  color: isCategory
                      ? const Color(0xFFD98A29)
                      : const Color(0xFFE3BD88),
                  width: 1.2,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          option.label,
          style: textTheme.labelLarge?.copyWith(
            fontSize: isCategory ? 13.5 : 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.deepBrown : AppColors.chaiBrown,
          ),
        ),
      ),
    );

    if (isCategory) {
      return Expanded(child: segment);
    }
    return segment;
  }
}

@ChaiPreview(name: 'Category & Quantity Segmented Controls', group: 'Controls')
Widget chaiSegmentedControlPreview() {
  return SizedBox(
    width: 340,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ChaiSegmentedControl<String>(
          options: const [
            (value: 'tap', label: 'Tap Power'),
            (value: 'helpers', label: 'Helpers'),
            (value: 'stalls', label: 'Stalls'),
          ],
          selected: 'tap',
          onChanged: (_) {},
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'UPGRADE SHOP',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AppColors.chaiBrown,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Buy',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.chaiBrown,
                  ),
                ),
                const SizedBox(width: 8),
                ChaiSegmentedControl<String>(
                  style: ChaiSegmentedStyle.compactQuantity,
                  options: const [
                    (value: '1', label: 'x1'),
                    (value: '10', label: 'x10'),
                    (value: 'max', label: 'Max'),
                  ],
                  selected: '1',
                  onChanged: (_) {},
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
