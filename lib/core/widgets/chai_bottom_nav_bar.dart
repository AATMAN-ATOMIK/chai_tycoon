import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// Navigation item metadata for [ChaiBottomNavBar].
final class ChaiNavItem {
  const ChaiNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Custom warm ivory 4-tab bottom navigation bar matching Paper's rounded
/// highlighted tab pills (`Stall`, `Upgrades`, `Franchise`, `Awards`).
class ChaiBottomNavBar extends StatelessWidget {
  const ChaiBottomNavBar({
    required this.selectedIndex,
    required this.onSelected,
    this.items = defaultItems,
    super.key,
  });

  static const List<ChaiNavItem> defaultItems = [
    ChaiNavItem(
      label: 'Stall',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront_rounded,
    ),
    ChaiNavItem(
      label: 'Upgrades',
      icon: Icons.trending_up_rounded,
      selectedIcon: Icons.trending_up_rounded,
    ),
    ChaiNavItem(
      label: 'Franchise',
      icon: Icons.add_business_outlined,
      selectedIcon: Icons.add_business_rounded,
    ),
    ChaiNavItem(
      label: 'Awards',
      icon: Icons.emoji_events_outlined,
      selectedIcon: Icons.emoji_events_rounded,
    ),
  ];

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<ChaiNavItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.ivoryCard,
        border: Border(
          top: BorderSide(color: Color(0xFFEACDA3), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _NavTabButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    textTheme: textTheme,
                    onTap: () => onSelected(i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.item,
    required this.selected,
    required this.textTheme,
    required this.onTap,
  });

  final ChaiNavItem item;
  final bool selected;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navSelectedBg : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: AppColors.navSelectedBorder, width: 1.2)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 24,
                color: selected
                    ? const Color(0xFF623918)
                    : AppColors.chaiBrown,
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? const Color(0xFF623918)
                      : const Color(0xFF785641),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

@ChaiPreview(name: 'Bottom Nav Bar', group: 'Navigation')
Widget chaiBottomNavBarPreview() => SizedBox(
      width: 360,
      child: ChaiBottomNavBar(
        selectedIndex: 0,
        onSelected: (_) {},
      ),
    );
