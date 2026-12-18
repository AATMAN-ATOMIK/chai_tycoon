/// Application-wide tuning constants and non-secret identifiers.
abstract final class AppConstants {
  static const String appName = 'Chai Empire';

  /// Game simulation runs at 10 Hz (100ms per tick).
  static const Duration tickDuration = Duration(milliseconds: 100);

  /// Background autosave cadence.
  static const Duration autosaveInterval = Duration(seconds: 10);

  /// Maximum offline duration that accrues coins.
  static const Duration maxOfflineDuration = Duration(hours: 8);

  /// Minimum away time before displaying the Welcome Back dialog.
  static const Duration minOfflineDialogThreshold = Duration(seconds: 60);

  /// Rewarded ad 2x boost duration.
  static const Duration adBoostDuration = Duration(minutes: 10);

  /// Instant Cash reward grants this duration of current CPS.
  static const Duration instantCashDuration = Duration(hours: 1);

  /// Cooldown between Instant Cash rewarded ad claims.
  static const Duration instantCashCooldown = Duration(minutes: 30);

  /// Tap combo cap and decay window.
  static const int maxCombo = 10;
  static const Duration comboDecayDuration = Duration(seconds: 2);
  static const double comboBonusPerStack = 0.05;

  /// Base coins earned per manual tap before upgrades and multipliers.
  static const double baseTapCoins = 1.0;

  /// Hard ceiling for all coin totals to keep IEEE-754 doubles finite.
  static const double maxCoins = 1e300;

  /// In-app purchase product identifier for Pro upgrade.
  static const String proProductId = 'chai_empire_pro';

  /// Google AdMob official test rewarded ad unit IDs (replace only at release).
  static const String androidTestRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String iosTestRewardedAdUnitId =
      'ca-app-pub-3940256099942544/1712485313';
}
