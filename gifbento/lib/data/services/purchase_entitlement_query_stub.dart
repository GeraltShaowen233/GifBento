import 'purchase_entitlement_query.dart';

PurchaseEntitlementQuery createPurchaseEntitlementQuery() =>
    const UnsupportedPurchaseEntitlementQuery();

class UnsupportedPurchaseEntitlementQuery implements PurchaseEntitlementQuery {
  const UnsupportedPurchaseEntitlementQuery();

  @override
  Future<StoreEntitlementCheck?> query(String productId) async => null;
}
