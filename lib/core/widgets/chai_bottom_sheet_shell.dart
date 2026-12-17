import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_icon_button.dart';
import 'chai_preview.dart';

/// Rounded cream bottom sheet shell with grab handle, title/subtitle header,
/// close `X` button, and optional footer action (e.g. `Restore purchases`).
class ChaiBottomSheetShell extends StatelessWidget {
  const ChaiBottomSheetShell({
    required this.title,
    required this.subtitle,
    required this.child,
    this.onClose,
    this.footer,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onClose;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.warmBorder, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dotInactive,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepBrown,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          color: AppColors.chaiBrown,
                        ),
                      ),
                    ],
                  ),
                ),
                ChaiIconButton(
                  icon: Icons.close_rounded,
                  size: 30,
                  iconSize: 16,
                  backgroundColor: AppColors.tan,
                  borderColor: AppColors.softBorder,
                  tooltip: 'Close',
                  onPressed: onClose,
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
            if (footer != null) ...[
              const SizedBox(height: 12),
              Center(child: footer!),
            ],
          ],
        ),
      ),
    );
  }
}

@ChaiPreview(name: 'Boosts & Shop Sheet Shell', group: 'Modals & Sheets')
Widget chaiBottomSheetShellPreview() => SizedBox(
      width: 360,
      child: ChaiBottomSheetShell(
        title: 'BOOSTS & SHOP',
        subtitle: 'Power up your chai empire',
        onClose: () {},
        footer: const Text(
          'Restore purchases',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.chaiBrown,
            decoration: TextDecoration.underline,
          ),
        ),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.ivoryCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.warmBorder),
          ),
          alignment: Alignment.center,
          child: const Text('Shop Offer Rows'),
        ),
      ),
    );
