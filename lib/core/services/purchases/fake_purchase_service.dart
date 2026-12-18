import 'purchase_service.dart';

/// Deterministic [PurchaseService] for local dev and automated tests.
final class FakePurchaseService implements PurchaseService {
  FakePurchaseService({
    this.shouldSucceed = true,
    this.purchased = false,
    this.storeAvailable = true,
  });

  bool shouldSucceed;
  bool purchased;
  bool storeAvailable;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool?> verifyProEntitlement() async {
    if (!storeAvailable) return null;
    return purchased;
  }

  @override
  Future<bool> purchasePro() async {
    if (!shouldSucceed) return false;
    purchased = true;
    return true;
  }

  @override
  Future<bool> restorePurchases() async => storeAvailable && purchased;

  @override
  void dispose() {}
}
