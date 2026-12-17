import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_coin_balance_pill.dart';
import 'chai_preview.dart';

/// Top header for sub-screens (`Upgrades`, `Open a Franchise`, `Awards`) with
/// an uppercase eyebrow, large display title, and optional trailing badge.
class ChaiScreenHeader extends StatelessWidget {
  const ChaiScreenHeader({
    required this.title,
    this.eyebrow = 'CHAI EMPIRE',
    this.trailing,
    super.key,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                eyebrow,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                  color: AppColors.chaiBrown,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: textTheme.displayMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepBrown,
                  letterSpacing: -0.4,
                  height: 1.08,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

@ChaiPreview(name: 'Upgrades Header', group: 'HUD & Headers')
Widget chaiScreenHeaderUpgradesPreview() => const SizedBox(
      width: 340,
      child: ChaiScreenHeader(
        title: 'Upgrades',
        trailing: ChaiCoinBalancePill(balanceText: '12.4M', compact: true),
      ),
    );

@ChaiPreview(name: 'Franchise Header', group: 'HUD & Headers')
Widget chaiScreenHeaderFranchisePreview() => const SizedBox(
      width: 340,
      child: ChaiScreenHeader(
        title: 'Open a Franchise',
        trailing: ChaiCoinBalancePill(balanceText: '35.0M', compact: true),
      ),
    );
