import 'purchase_entitlement_query.dart';
import 'purchase_entitlement_query_stub.dart'
    if (dart.library.io) 'purchase_entitlement_query_native.dart'
    as implementation;

PurchaseEntitlementQuery createPurchaseEntitlementQuery() =>
    implementation.createPurchaseEntitlementQuery();
