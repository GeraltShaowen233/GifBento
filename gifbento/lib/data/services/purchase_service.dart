import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import 'purchase_entitlement_query.dart';
import 'purchase_entitlement_query_provider.dart';

const lifetimeProductId = 'gifbento_pro_lifetime';

enum StorePurchaseState { pending, purchased, restored, canceled, error }

class StorePurchaseUpdate {
  const StorePurchaseUpdate({
    required this.productId,
    required this.state,
    this.message,
    this.complete,
  });

  final String productId;
  final StorePurchaseState state;
  final String? message;
  final Future<void> Function()? complete;
}

abstract interface class PurchaseService {
  Stream<StorePurchaseUpdate> get updates;
  String? get localizedPrice;
  bool get isAvailable;
  bool? get ownsLifetime;
  bool get hasPendingPurchase;

  Future<void> initialize();
  Future<void> refreshEntitlement();
  Future<void> completePendingEntitlementPurchases();
  Future<bool> buyLifetime();
  Future<void> restorePurchases();
  void dispose();
}

class StorePurchaseService implements PurchaseService {
  StorePurchaseService({PurchaseEntitlementQuery? entitlementQuery})
    : _entitlementQuery = entitlementQuery ?? createPurchaseEntitlementQuery();

  final PurchaseEntitlementQuery _entitlementQuery;
  final _controller = StreamController<StorePurchaseUpdate>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  ProductDetails? _product;
  bool _available = false;
  bool? _ownsLifetime;
  bool _hasPendingPurchase = false;
  List<PurchaseDetails> _pendingEntitlementCompletions = const [];
  final Set<String> _completedPurchaseKeys = {};

  @override
  Stream<StorePurchaseUpdate> get updates => _controller.stream;

  @override
  String? get localizedPrice => _product?.price;

  @override
  bool get isAvailable => _available && _product != null;

  @override
  bool? get ownsLifetime => _ownsLifetime;

  @override
  bool get hasPendingPurchase => _hasPendingPurchase;

  @override
  Future<void> initialize() async {
    _subscription ??= InAppPurchase.instance.purchaseStream.listen(
      _onPurchases,
      onError: _onPurchaseStreamError,
    );
    await _refreshProductDetails();
    await refreshEntitlement();
  }

  @override
  Future<void> refreshEntitlement() async {
    if (!_available || _product == null) await _refreshProductDetails();
    final result = await _entitlementQuery.query(lifetimeProductId);
    if (result == null) return;
    _ownsLifetime = result.ownsLifetime;
    _hasPendingPurchase = result.hasPendingPurchase;
    _pendingEntitlementCompletions = result.pendingCompletions;
  }

  Future<void> _refreshProductDetails() async {
    try {
      _available = await InAppPurchase.instance.isAvailable();
      if (!_available) return;
      final response = await InAppPurchase.instance.queryProductDetails({
        lifetimeProductId,
      });
      if (response.productDetails.isNotEmpty) {
        _product = response.productDetails.first;
      }
    } catch (_) {
      _available = false;
    }
  }

  @override
  Future<void> completePendingEntitlementPurchases() async {
    final pending = _pendingEntitlementCompletions;
    _pendingEntitlementCompletions = const [];
    for (final purchase in pending) {
      await _completeOnce(purchase);
    }
  }

  @override
  Future<bool> buyLifetime() async {
    final product = _product;
    if (product == null) {
      throw StateError('商店暂时无法提供永久版，请稍后重试。');
    }
    return InAppPurchase.instance.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  @override
  Future<void> restorePurchases() => InAppPurchase.instance.restorePurchases();

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      if (purchase.productID != lifetimeProductId) continue;
      final state = switch (purchase.status) {
        PurchaseStatus.pending => StorePurchaseState.pending,
        PurchaseStatus.purchased => StorePurchaseState.purchased,
        PurchaseStatus.restored => StorePurchaseState.restored,
        PurchaseStatus.canceled => StorePurchaseState.canceled,
        PurchaseStatus.error => StorePurchaseState.error,
      };
      _controller.add(
        StorePurchaseUpdate(
          productId: purchase.productID,
          state: state,
          message: purchase.error?.message,
          complete: purchase.pendingCompletePurchase ? () => _completeOnce(purchase) : null,
        ),
      );
    }
  }

  Future<void> _completeOnce(PurchaseDetails purchase) async {
    final key = purchase.purchaseID ?? purchase.verificationData.serverVerificationData;
    if (key.isNotEmpty && _completedPurchaseKeys.contains(key)) return;
    await InAppPurchase.instance.completePurchase(purchase);
    if (key.isNotEmpty) _completedPurchaseKeys.add(key);
  }

  void _onPurchaseStreamError(Object error, StackTrace stackTrace) {
    _controller.add(
      const StorePurchaseUpdate(
        productId: lifetimeProductId,
        state: StorePurchaseState.error,
        message: '商店购买状态连接中断，请稍后重试。',
      ),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
