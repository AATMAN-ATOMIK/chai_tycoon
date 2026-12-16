/// Abstraction over rewarded ad loading and display.
abstract interface class AdsService {
  bool get isRewardedAdReady;
  Future<void> initialize();
  Future<bool> showRewardedAd();
  void dispose();
}
