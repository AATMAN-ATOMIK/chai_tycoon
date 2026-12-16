import 'purchase_service.dart';

/// Deterministic [PurchaseService] for local dev and automated tests.
final class FakePurchaseService implements PurchaseService {
  FakePurchaseService({this.shouldSucceed = true});

  bool shouldSucceed;
  bool purchased = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> purchasePro() async {
    if (!shouldSucceed) return false;
    purchased = true;
    return true;
  }

  @override
  Future<bool> restorePurchases() async => purchased;

  @override
  void dispose() {}
}
