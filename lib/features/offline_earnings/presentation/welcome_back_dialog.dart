import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_gold_coin_icon.dart';
import '../../../core/widgets/chai_level_badge.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../../core/widgets/chai_ribbon_header.dart';
import '../../game/domain/offline_calculator.dart';
import '../../game/presentation/game_controller.dart';
import 'widgets/sleeping_stall_illustration.dart';

/// Displays offline earnings with a blurred backdrop matching Paper's
/// `Chai Empire · Welcome back` modal.
Future<void> showWelcomeBackDialog(
  BuildContext context,
  OfflineEarningsResult result,
) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss Welcome Back dialog',
    barrierColor: const Color(0x883B2212),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              type: MaterialType.transparency,
              child: WelcomeBackDialog(result: result),
            ),
          ),
        ),
      );
    },
  );
}

/// Welcome Back offline-earnings modal card.
class WelcomeBackDialog extends ConsumerStatefulWidget {
  const WelcomeBackDialog({
    required this.result,
    super.key,
  });

  final OfflineEarningsResult result;

  @override
  ConsumerState<WelcomeBackDialog> createState() => _WelcomeBackDialogState();
}

class _WelcomeBackDialogState extends ConsumerState<WelcomeBackDialog> {
  bool _claimingDouble = false;

  Future<void> _onWatchAdDouble() async {
    if (_claimingDouble) return;
    setState(() => _claimingDouble = true);
    await ref
        .read(gameControllerProvider.notifier)
        .claimDoubleOfflineBonus(widget.result.earnedCoins);
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final earnedText = NumberFormatter.format(widget.result.earnedCoins);
    final doubleText = NumberFormatter.format(widget.result.earnedCoins * 2);
    final awayText =
        DurationFormatter.formatElapsed(widget.result.cappedDuration);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 22),
            padding: const EdgeInsets.fromLTRB(16, 34, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.ivoryCard,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.warmBorder, width: 1.6),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x402C180A),
                  offset: Offset(0, 10),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SleepingStallIllustration(),
                const SizedBox(height: 12),
                Text(
                  'Your stalls earned while you were away',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.chaiBrown,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: ChaiLevelBadge(
                    label: 'Away for $awayText',
                    leadingIcon: Icons.schedule_rounded,
                    borderColor: AppColors.softBorder,
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _CoinRewardBox(amountText: '+ $earnedText'),
                const SizedBox(height: 14),
                ChaiChunkyButton(
                  onPressed: _claimingDouble ? null : _onWatchAdDouble,
                  tone: ChaiButtonTone.purple,
                  height: 48,
                  borderRadius: 14,
                  shadowDepth: 3.5,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.purpleBadgeBg,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 16,
                          color: AppColors.cream,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _claimingDouble
                              ? 'Claiming 2x...'
                              : 'Watch Ad - Claim 2x ($doubleText)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: ChaiChunkyButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tone: ChaiButtonTone.outlined,
                    width: 175,
                    height: 36,
                    borderRadius: 12,
                    child: Text(
                      'Claim $earnedText',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepBrown,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            child: ChaiRibbonHeader(title: 'Welcome Back!'),
          ),
        ],
      ),
    );
  }
}

class _CoinRewardBox extends StatelessWidget {
  const _CoinRewardBox({required this.amountText});

  final String amountText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.warmHighlight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.floatingRewardBorder, width: 1.4),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            left: 14,
            top: 10,
            child: Icon(Icons.auto_awesome, size: 12, color: Color(0xFFE39A25)),
          ),
          const Positioned(
            left: 28,
            bottom: 10,
            child: Icon(Icons.auto_awesome, size: 9, color: Color(0xFFE39A25)),
          ),
          const Positioned(
            right: 14,
            top: 12,
            child: Icon(Icons.auto_awesome, size: 13, color: Color(0xFFE39A25)),
          ),
          const Positioned(
            right: 30,
            bottom: 9,
            child: Icon(Icons.auto_awesome, size: 9, color: Color(0xFFE39A25)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ChaiGoldCoinIcon(size: 36),
              const SizedBox(width: 10),
              Text(
                amountText,
                style: textTheme.displayMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepBrown,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

@ChaiPreview(
  name: 'Welcome Back Modal',
  group: 'Screens',
  size: Size(390, 580),
)
Widget welcomeBackDialogPreview() => ProviderScope(
      child: const WelcomeBackDialog(
        result: OfflineEarningsResult(
          awayDuration: Duration(hours: 5, minutes: 12),
          cappedDuration: Duration(hours: 5, minutes: 12),
          earnedCoins: 2400000,
          shouldShowDialog: true,
        ),
      ),
    );
