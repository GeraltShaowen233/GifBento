import 'package:in_app_purchase/in_app_purchase.dart';

class StoreEntitlementCheck {
  const StoreEntitlementCheck({
    required this.ownsLifetime,
    this.hasPendingPurchase = false,
    this.pendingCompletions = const [],
  });

  final bool ownsLifetime;
  final bool hasPendingPurchase;
  final List<PurchaseDetails> pendingCompletions;
}

abstract interface class PurchaseEntitlementQuery {
  /// Returns null when the store cannot be reached. A non-null result is
  /// authoritative and may safely replace the local entitlement cache.
  Future<StoreEntitlementCheck?> query(String productId);
}
