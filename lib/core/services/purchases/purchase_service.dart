/// Abstraction over in-app purchases (Pro ad-free + permanent 2x).
abstract interface class PurchaseService {
  Future<void> initialize();
  Future<bool> purchasePro();
  Future<bool> restorePurchases();
  void dispose();
}
