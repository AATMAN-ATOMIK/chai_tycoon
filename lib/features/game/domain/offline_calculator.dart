import '../../../core/constants/app_constants.dart';

/// Outcome of an offline earnings check at startup or resume.
final class OfflineEarningsResult {
  const OfflineEarningsResult({
    required this.awayDuration,
    required this.cappedDuration,
    required this.earnedCoins,
    required this.shouldShowDialog,
  });

  final Duration awayDuration;
  final Duration cappedDuration;
  final double earnedCoins;
  final bool shouldShowDialog;
}

/// Pure Dart calculator for idle offline coin accumulation.
abstract final class OfflineCalculator {
  /// Calculates coins earned at 100% of [cps] while away from [lastSavedAt] to [now].
  ///
  /// Elapsed time is capped at [maxDuration] (default 8h). [shouldShowDialog]
  /// is true only when strictly away longer than [minThreshold] (default 60s)
  /// and [earnedCoins] > 0.
  static OfflineEarningsResult calculate({
    required DateTime lastSavedAt,
    required DateTime now,
    required double cps,
    Duration maxDuration = AppConstants.maxOfflineDuration,
    Duration minThreshold = AppConstants.minOfflineDialogThreshold,
  }) {
    final safeNow = now.toUtc();
    final safeSaved = lastSavedAt.toUtc();
    final rawAway = safeNow.isAfter(safeSaved)
        ? safeNow.difference(safeSaved)
        : Duration.zero;

    final capped = rawAway > maxDuration ? maxDuration : rawAway;
    final safeCps = (cps.isNaN || cps.isInfinite || cps < 0) ? 0.0 : cps;
    final elapsedSeconds = capped.inMilliseconds / 1000.0;
    final rawEarned = safeCps * elapsedSeconds;
    final earned = (!rawEarned.isFinite || rawEarned > AppConstants.maxCoins)
        ? AppConstants.maxCoins
        : rawEarned;

    final shouldShow = rawAway > minThreshold && earned > 0;

    return OfflineEarningsResult(
      awayDuration: rawAway,
      cappedDuration: capped,
      earnedCoins: earned,
      shouldShowDialog: shouldShow,
    );
  }
}
