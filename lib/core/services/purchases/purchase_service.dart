/// Abstraction over in-app purchases (Pro ad-free + permanent 2x).
abstract interface class PurchaseService {
  Future<void> initialize();

  /// Queries the store to verify whether Pro is currently entitled.
  ///
  /// Returns `true` if confirmed owned, `false` if confirmed not owned,
  /// or `null` if the store cannot be reached / is unavailable offline.
  Future<bool?> verifyProEntitlement();

  Future<bool> purchasePro();
  Future<bool> restorePurchases();
  void dispose();
}
