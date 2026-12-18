import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/number_formatter.dart';
import '../../../core/widgets/chai_chunky_button.dart';
import '../../../core/widgets/chai_ribbon_header.dart';
import '../../game/domain/game_state.dart';
import '../data/cloud_sync_service.dart';

enum SaveConflictChoice { keepLocal, useCloud }

/// Presents a choice dialog styled to match Chai Empire's modal cards when
/// local and cloud saves diverge or are too close to merge automatically.
Future<SaveConflictChoice?> showSaveConflictDialog(
  BuildContext context,
  PendingSaveConflict conflict,
) {
  return showGeneralDialog<SaveConflictChoice>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Choose which save to keep',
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
              child: SaveConflictDialog(conflict: conflict),
            ),
          ),
        ),
      );
    },
  );
}

/// Modal card letting the player choose between their local device save and
/// their cloud backup save.
class SaveConflictDialog extends ConsumerWidget {
  const SaveConflictDialog({required this.conflict, super.key});

  final PendingSaveConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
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
                Text(
                  conflict.reason,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    color: AppColors.chaiBrown,
                  ),
                ),
                const SizedBox(height: 12),
                _SaveSummaryCard(
                  label: 'This Device',
                  state: conflict.localState,
                ),
                const SizedBox(height: 8),
                _SaveSummaryCard(
                  label: 'Cloud Backup',
                  state: conflict.remoteState,
                ),
                const SizedBox(height: 14),
                ChaiChunkyButton(
                  onPressed: () =>
                      Navigator.of(context).pop(SaveConflictChoice.keepLocal),
                  tone: ChaiButtonTone.saffron,
                  height: 44,
                  borderRadius: 14,
                  child: const Text(
                    'Keep This Device',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ChaiChunkyButton(
                  onPressed: () =>
                      Navigator.of(context).pop(SaveConflictChoice.useCloud),
                  tone: ChaiButtonTone.outlined,
                  height: 40,
                  borderRadius: 12,
                  child: const Text(
                    'Load Cloud Backup',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepBrown,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            child: ChaiRibbonHeader(title: 'Save Conflict'),
          ),
        ],
      ),
    );
  }
}

class _SaveSummaryCard extends StatelessWidget {
  const _SaveSummaryCard({required this.label, required this.state});

  final String label;
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warmHighlight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.softBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.deepBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Franchises: ${state.franchiseCount} · '
            'Prestige coins: ${NumberFormatter.format(state.totalCoinsForPrestige)} · '
            'Awards: ${state.claimedAchievementIds.length}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.chaiBrown,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
