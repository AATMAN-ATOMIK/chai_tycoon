import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_chunky_button.dart';
import 'chai_preview.dart';

/// Purple 3D rewarded ad banner shown on the main Stall screen.
class ChaiRewardedAdBanner extends StatelessWidget {
  const ChaiRewardedAdBanner({
    required this.title,
    this.subtitle = 'REWARDED BOOST',
    this.onPressed,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ChaiChunkyButton(
      onPressed: onPressed,
      tone: ChaiButtonTone.purple,
      height: 54,
      borderRadius: 16,
      shadowDepth: 3.5,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.purpleBadgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 20,
              color: AppColors.cream,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFFF9F2),
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.purpleSublabel,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.cream,
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(name: 'Rewarded Ad Banner', group: 'Banners')
Widget chaiRewardedAdBannerPreview() => SizedBox(
      width: 340,
      child: ChaiRewardedAdBanner(
        title: 'Watch Ad: 2x Earnings for 10 min',
        onPressed: () {},
      ),
    );
