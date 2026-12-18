import 'dart:math' as math;

/// Pure-Dart lifetime score calculation shared across cloud saves and leaderboards.
///
/// Formula: `floor(log10(max(lifetimeCoins, 1)) * 1000)`.
/// Replicated server-side in Edge Functions.
abstract final class ScoreCalculator {
  static const int scale = 1000;
  static const int maxValidScore = 300000; // log10(1e300) * 1000

  static int computeLifetimeScore(double lifetimeCoins) {
    if (!lifetimeCoins.isFinite || lifetimeCoins <= 1.0) {
      return 0;
    }
    final log10 = math.log(lifetimeCoins) / math.ln10;
    if (!log10.isFinite || log10 <= 0.0) {
      return 0;
    }
    // Add tiny epsilon to counteract IEEE-754 log(1000)/ln(10) = 2.9999999999999996.
    final score = (log10 * scale + 1e-9).floor();
    return score.clamp(0, maxValidScore);
  }
}
