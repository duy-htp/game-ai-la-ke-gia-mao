import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

import '../domain/monetization_state.dart';
import '../domain/purchase_service.dart';

class RevenueCatPurchaseService implements PurchaseService {
  RevenueCatPurchaseService(this._publicSdkKey);
  final String _publicSdkKey;
  rc.StoreProduct? _removeAdsProduct;

  @override
  Future<void> identify(String authenticatedUserId) async {
    if (_publicSdkKey.isEmpty) return;
    if (!await rc.Purchases.isConfigured) {
      final configuration = rc.PurchasesConfiguration(_publicSdkKey)
        ..appUserID = authenticatedUserId
        ..automaticDeviceIdentifierCollectionEnabled = false
        ..entitlementVerificationMode =
            rc.EntitlementVerificationMode.informational;
      await rc.Purchases.configure(configuration);
    } else if (await rc.Purchases.appUserID != authenticatedUserId) {
      await rc.Purchases.logIn(authenticatedUserId);
    }
  }

  @override
  Future<StoreProduct?> loadRemoveAdsProduct() async {
    if (_publicSdkKey.isEmpty || !await rc.Purchases.isConfigured) return null;
    final products = await rc.Purchases.getProducts(const [
      MonetizationProducts.removeAds,
    ], productCategory: rc.ProductCategory.nonSubscription);
    if (products.isEmpty) return null;
    _removeAdsProduct = products.first;
    return StoreProduct(
      id: products.first.identifier,
      localizedPrice: products.first.priceString,
    );
  }

  @override
  Future<PurchaseOutcome> purchaseRemoveAds() async {
    final product = _removeAdsProduct;
    if (product == null) return PurchaseOutcome.unavailable;
    try {
      await rc.Purchases.purchase(rc.PurchaseParams.storeProduct(product));
      return PurchaseOutcome.submitted;
    } on PlatformException catch (error) {
      return rc.PurchasesErrorHelper.getErrorCode(error) ==
              rc.PurchasesErrorCode.purchaseCancelledError
          ? PurchaseOutcome.cancelled
          : PurchaseOutcome.failed;
    } catch (_) {
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<RestoreOutcome> restorePurchases() async {
    if (_publicSdkKey.isEmpty || !await rc.Purchases.isConfigured) {
      return RestoreOutcome.unavailable;
    }
    try {
      final info = await rc.Purchases.restorePurchases();
      return info.entitlements.active.containsKey('remove_ads')
          ? RestoreOutcome.submitted
          : RestoreOutcome.nothingToRestore;
    } catch (_) {
      return RestoreOutcome.failed;
    }
  }
}
