import 'dart:io';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'purchase_entitlement_query.dart';

PurchaseEntitlementQuery createPurchaseEntitlementQuery() => const NativePurchaseEntitlementQuery();

class NativePurchaseEntitlementQuery implements PurchaseEntitlementQuery {
  const NativePurchaseEntitlementQuery();

  static const _iosChannel = MethodChannel('gifbento/purchase_entitlements');

  @override
  Future<StoreEntitlementCheck?> query(String productId) async {
    try {
      if (Platform.isAndroid) return await _queryGooglePlay(productId);
      if (Platform.isIOS) {
        final owned = await _iosChannel.invokeMethod<bool>(
          'ownsLifetimeProduct',
          {'productId': productId},
        );
        return owned == null ? null : StoreEntitlementCheck(ownsLifetime: owned);
      }
    } on PlatformException {
      return null;
    } on UnsupportedError {
      return null;
    }
    return null;
  }

  Future<StoreEntitlementCheck?> _queryGooglePlay(String productId) async {
    final addition = InAppPurchase.instance
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final response = await addition.queryPastPurchases();
    if (response.error != null) return null;
    final productPurchases = response.pastPurchases
        .where((purchase) => purchase.productID == productId)
        .toList(growable: false);
    final purchases = productPurchases
        .where(
          (purchase) =>
              purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored,
        )
        .toList(growable: false);
    return StoreEntitlementCheck(
      ownsLifetime: purchases.isNotEmpty,
      hasPendingPurchase: productPurchases.any(
        (purchase) => purchase.status == PurchaseStatus.pending,
      ),
      pendingCompletions: purchases
          .where((purchase) => purchase.pendingCompletePurchase)
          .toList(growable: false),
    );
  }
}
