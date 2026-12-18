import 'dart:math' as math;

import '../../game/domain/game_state.dart';

/// Outcome of comparing a local save and a remote cloud save.
///
/// Device clocks (`lastSavedAt`) are intentionally NEVER consulted.
enum CloudConflictOutcome { useLocal, useRemote, needsUserChoice }

/// Detailed comparison result returned by [SaveConflictResolver].
final class SaveConflictDecision {
  const SaveConflictDecision({required this.outcome, required this.reason});

  final CloudConflictOutcome outcome;
  final String reason;
}

/// Pure-Dart conflict resolution between local and remote [GameState] snapshots.
///
/// Rules:
/// 1. Compare `franchiseCount`; higher wins automatically unless the other save
///    has meaningful independent progress (e.g. extra claimed achievements or
///    significantly more taps / upgrades).
/// 2. Compare `totalCoinsForPrestige`; higher wins automatically when the two
///    saves are clearly separated (beyond [closeToleranceRatio]).
/// 3. If the saves are close or diverge (each has progress the other lacks),
///    return [CloudConflictOutcome.needsUserChoice] so the player can decide.
/// 4. Device clocks (`lastSavedAt`) are never trusted or inspected.
abstract final class SaveConflictResolver {
  /// Relative difference threshold below which prestige coins are treated as close.
  static const double closeToleranceRatio = 0.05;

  /// Absolute prestige coin difference treated as negligible when coins are small.
  static const double closeAbsoluteThreshold = 100.0;

  static SaveConflictDecision resolve({
    required GameState local,
    required GameState remote,
  }) {
    final localOnlyAchievements = local.claimedAchievementIds.difference(
      remote.claimedAchievementIds,
    );
    final remoteOnlyAchievements = remote.claimedAchievementIds.difference(
      local.claimedAchievementIds,
    );
    final achievementsDiverge =
        localOnlyAchievements.isNotEmpty && remoteOnlyAchievements.isNotEmpty;

    if (achievementsDiverge) {
      return const SaveConflictDecision(
        outcome: CloudConflictOutcome.needsUserChoice,
        reason: 'Both saves have different claimed achievements.',
      );
    }

    // Rule 1: Franchise count dominates when the trailing save lacks unique progress.
    if (local.franchiseCount != remote.franchiseCount) {
      final localAhead = local.franchiseCount > remote.franchiseCount;
      final trailing = localAhead ? remote : local;
      final leading = localAhead ? local : remote;

      final trailingHasUniqueAchievements = trailing.claimedAchievementIds
          .difference(leading.claimedAchievementIds)
          .isNotEmpty;
      final trailingHasMorePrestigeCoins =
          trailing.totalCoinsForPrestige > leading.totalCoinsForPrestige * 1.1;

      if (trailingHasUniqueAchievements || trailingHasMorePrestigeCoins) {
        return const SaveConflictDecision(
          outcome: CloudConflictOutcome.needsUserChoice,
          reason:
              'One save has more franchises while the other has unique progress.',
        );
      }

      return SaveConflictDecision(
        outcome: localAhead
            ? CloudConflictOutcome.useLocal
            : CloudConflictOutcome.useRemote,
        reason: localAhead
            ? 'Local save has a higher franchise count.'
            : 'Cloud save has a higher franchise count.',
      );
    }

    // Rule 2: Compare lifetime coins for prestige.
    final localPrestige = local.totalCoinsForPrestige;
    final remotePrestige = remote.totalCoinsForPrestige;
    final diff = (localPrestige - remotePrestige).abs();
    final maxPrestige = math.max(localPrestige, remotePrestige);
    final isClose =
        diff <= closeAbsoluteThreshold ||
        (maxPrestige > 0 && diff / maxPrestige <= closeToleranceRatio);

    if (!isClose) {
      final localAhead = localPrestige > remotePrestige;
      final trailing = localAhead ? remote : local;
      final leading = localAhead ? local : remote;

      final trailingHasUniqueAchievements = trailing.claimedAchievementIds
          .difference(leading.claimedAchievementIds)
          .isNotEmpty;
      final trailingHasMoreTaps =
          trailing.totalTaps > leading.totalTaps &&
          (trailing.totalTaps - leading.totalTaps) >= 25;

      if (trailingHasUniqueAchievements || trailingHasMoreTaps) {
        return const SaveConflictDecision(
          outcome: CloudConflictOutcome.needsUserChoice,
          reason: 'Saves diverged across prestige coins and other progress.',
        );
      }

      return SaveConflictDecision(
        outcome: localAhead
            ? CloudConflictOutcome.useLocal
            : CloudConflictOutcome.useRemote,
        reason: localAhead
            ? 'Local save has more lifetime prestige coins.'
            : 'Cloud save has more lifetime prestige coins.',
      );
    }

    // Equal or close prestige coins: check if one strictly dominates on secondary metrics.
    final localHasExtraAch = localOnlyAchievements.isNotEmpty;
    final remoteHasExtraAch = remoteOnlyAchievements.isNotEmpty;
    if (localHasExtraAch != remoteHasExtraAch) {
      // Wait: if prestige coins are meaningfully opposite of achievements, ask user.
      final localHigherPrestige = localPrestige > remotePrestige;
      if (localHasExtraAch &&
          !localHigherPrestige &&
          remotePrestige - localPrestige > closeAbsoluteThreshold) {
        return const SaveConflictDecision(
          outcome: CloudConflictOutcome.needsUserChoice,
          reason: 'Local has extra achievements while cloud has more coins.',
        );
      }
      if (remoteHasExtraAch &&
          localHigherPrestige &&
          localPrestige - remotePrestige > closeAbsoluteThreshold) {
        return const SaveConflictDecision(
          outcome: CloudConflictOutcome.needsUserChoice,
          reason: 'Cloud has extra achievements while local has more coins.',
        );
      }
      return SaveConflictDecision(
        outcome: localHasExtraAch
            ? CloudConflictOutcome.useLocal
            : CloudConflictOutcome.useRemote,
        reason: localHasExtraAch
            ? 'Local save has additional achievements.'
            : 'Cloud save has additional achievements.',
      );
    }

    // Identical gameplay progress (ignoring timestamps and isPro).
    if (local.totalTaps == remote.totalTaps &&
        local.totalUpgradesBought == remote.totalUpgradesBought &&
        local.coins == remote.coins &&
        local.totalCoinsForPrestige == remote.totalCoinsForPrestige) {
      return const SaveConflictDecision(
        outcome: CloudConflictOutcome.useLocal,
        reason: 'Local and cloud saves match.',
      );
    }

    // Close or diverging progress with same franchise count.
    return const SaveConflictDecision(
      outcome: CloudConflictOutcome.needsUserChoice,
      reason: 'Local and cloud saves are close or have diverging progress.',
    );
  }
}
