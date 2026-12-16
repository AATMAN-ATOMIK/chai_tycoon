import 'ads_service.dart';

/// Deterministic [AdsService] for local dev and automated tests.
final class FakeAdsService implements AdsService {
  FakeAdsService({this.shouldGrantReward = true, this.ready = true});

  bool shouldGrantReward;
  bool ready;
  int showCount = 0;

  @override
  bool get isRewardedAdReady => ready;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> showRewardedAd() async {
    if (!ready) return false;
    showCount++;
    return shouldGrantReward;
  }

  @override
  void dispose() {}
}
