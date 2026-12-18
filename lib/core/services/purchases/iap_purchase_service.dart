import 'package:in_app_purchase/in_app_purchase.dart';

import '../../constants/app_constants.dart';
import 'purchase_service.dart';

/// Stubbed [PurchaseService] wrapping `in_app_purchase` for store integration.
final class IapPurchaseService implements PurchaseService {
  IapPurchaseService([this._iap]);

  final InAppPurchase? _iap;

  InAppPurchase get _client => _iap ?? InAppPurchase.instance;

  @override
  Future<void> initialize() async {
    await _client.isAvailable();
  }

  @override
  Future<bool?> verifyProEntitlement() async {
    try {
      final available = await _client.isAvailable();
      if (!available) return null;
      // Full receipt verification should listen to purchaseStream and validate
      // server-side. Until store receipts are confirmed, do not grant Pro.
      return false;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> purchasePro() async {
    final available = await _client.isAvailable();
    if (!available) return false;
    final response = await _client.queryProductDetails({
      AppConstants.proProductId,
    });
    if (response.productDetails.isEmpty) return false;
    final param = PurchaseParam(productDetails: response.productDetails.first);
    return _client.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<bool> restorePurchases() async {
    final available = await _client.isAvailable();
    if (!available) return false;
    await _client.restorePurchases();
    return true;
  }

  @override
  void dispose() {}
}
