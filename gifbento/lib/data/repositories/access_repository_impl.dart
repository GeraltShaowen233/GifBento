import 'dart:async';

import '../../domain/models/access_status.dart';
import '../../domain/models/weekly_usage.dart';
import '../../domain/repositories/access_repository.dart';
import '../services/purchase_service.dart';
import '../services/usage_storage.dart';

class AccessRepositoryImpl implements AccessRepository {
  AccessRepositoryImpl(this._storage, this._purchases, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final UsageStorage _storage;
  final PurchaseService _purchases;
  final DateTime Function() _now;
  final _controller = StreamController<AccessStatus>.broadcast();
  StreamSubscription<StorePurchaseUpdate>? _purchaseSubscription;
  Future<void> _storeOperations = Future<void>.value();
  Future<void>? _initialization;
  AccessStatus _status = const AccessStatus();
  WeeklyUsage? _usage;
  bool _disposed = false;

  @override
  AccessStatus get status => _status;

  @override
  Stream<AccessStatus> get statusChanges => _controller.stream;

  @override
  Future<void> initialize() {
    _purchaseSubscription ??= _purchases.updates.listen((update) {
      unawaited(_enqueueStoreOperation(() => _handlePurchase(update)));
    });
    return _initialization ??= _enqueueStoreOperation(_initialize);
  }

  Future<void> _initialize() async {
    try {
      _usage = await _storage.load(_now());
    } catch (_) {
      _usage = WeeklyUsage(weekStartedOn: WeeklyUsage.weekStart(_now()), used: 0);
    }

    var cachedPro = false;
    try {
      cachedPro = await _storage.loadProCache();
    } catch (_) {
      // The store remains the source of truth if the local cache is unavailable.
    }

    try {
      await _purchases.initialize();
    } catch (_) {
      _emit(
        _status.copyWith(
          isLoading: false,
          isPro: cachedPro,
          usedThisWeek: _usage!.used,
          message: '暂时无法连接商店，已使用设备上的权益记录。',
        ),
      );
      return;
    }

    final storePro = _purchases.ownsLifetime;
    if (storePro != null) await _saveProCacheBestEffort(storePro);
    _emit(
      _status.copyWith(
        isLoading: false,
        isPro: storePro ?? cachedPro,
        usedThisWeek: _usage!.used,
        isStoreAvailable: _purchases.isAvailable,
        isPurchasing: _purchases.hasPendingPurchase,
        localizedPrice: _purchases.localizedPrice,
        message: _purchases.hasPendingPurchase ? '付款仍在等待商店确认。' : null,
        clearMessage: !_purchases.hasPendingPurchase,
      ),
    );
    if (storePro == true) await _completeRecoveredPurchases();
  }

  @override
  Future<void> refreshEntitlement() async {
    await initialize();
    await _enqueueStoreOperation(() async {
      final storePro = await _refreshStoreEntitlement();
      if (storePro == true) await _completeRecoveredPurchases();
    });
  }

  Future<bool?> _refreshStoreEntitlement() async {
    try {
      await _purchases.refreshEntitlement();
    } catch (_) {
      return null;
    }
    final storePro = _purchases.ownsLifetime;
    if (storePro == null) return null;
    final wasPro = _status.isPro;
    await _saveProCacheBestEffort(storePro);
    final pending = _purchases.hasPendingPurchase;
    _emit(
      _status.copyWith(
        isPro: storePro,
        isStoreAvailable: _purchases.isAvailable,
        isPurchasing: pending,
        localizedPrice: _purchases.localizedPrice,
        message: wasPro && !storePro
            ? '商店记录显示永久版已退款或撤销。'
            : pending
            ? '付款仍在等待商店确认。'
            : null,
        clearMessage: !pending && !(wasPro && !storePro),
      ),
    );
    return storePro;
  }

  @override
  Future<bool> canSaveNow() async {
    if (_status.isPro) return true;
    final usage = (_usage ?? await _storage.load(_now())).rolledOver(_now());
    if (_usage?.weekStartedOn != usage.weekStartedOn) {
      _usage = usage;
      await _storage.save(usage);
      _emit(_status.copyWith(usedThisWeek: usage.used));
    }
    return !_status.isLoading && usage.used < _status.weeklyLimit;
  }

  @override
  Future<bool> recordSuccessfulSave() async {
    if (_status.isPro) return true;
    final usage = (_usage ?? await _storage.load(_now())).rolledOver(_now());
    if (usage.used >= _status.weeklyLimit) return false;
    _usage = usage.recordUse(_now());
    await _storage.save(_usage!);
    _emit(_status.copyWith(usedThisWeek: _usage!.used));
    return true;
  }

  @override
  Future<void> purchaseLifetime() async {
    await initialize();
    await _enqueueStoreOperation(() async {
      _emit(_status.copyWith(isPurchasing: true, clearMessage: true));
      try {
        final launched = await _purchases.buyLifetime();
        if (!launched) {
          _emit(
            _status.copyWith(
              isPurchasing: false,
              message: '未能打开商店付款页面，请稍后重试。',
            ),
          );
        }
      } catch (error) {
        _emit(_status.copyWith(isPurchasing: false, message: _messageFor(error)));
      }
    });
  }

  @override
  Future<void> restorePurchases() async {
    await initialize();
    await _enqueueStoreOperation(() async {
      _emit(_status.copyWith(isPurchasing: true, clearMessage: true));
      try {
        await _purchases.restorePurchases();
        final storePro = await _refreshStoreEntitlement();
        if (storePro == true) {
          _emit(_status.copyWith(isPurchasing: false, message: '永久版已恢复。'));
          await _completeRecoveredPurchases();
        } else if (storePro == false && !_purchases.hasPendingPurchase) {
          _emit(
            _status.copyWith(
              isPurchasing: false,
              message: '当前商店账号没有可恢复的永久版购买。',
            ),
          );
        } else if (storePro == null) {
          _emit(
            _status.copyWith(
              isPurchasing: false,
              message: '恢复请求已提交，但暂时无法核验结果，请检查网络后重试。',
            ),
          );
        }
      } catch (error) {
        _emit(_status.copyWith(isPurchasing: false, message: _messageFor(error)));
      }
    });
  }

  Future<void> _handlePurchase(StorePurchaseUpdate update) async {
    if (update.productId != lifetimeProductId) return;
    switch (update.state) {
      case StorePurchaseState.purchased:
      case StorePurchaseState.restored:
        final verified = await _verifyCurrentPurchase();
        if (verified != true) {
          _emit(
            _status.copyWith(
              isPurchasing: false,
              message: verified == false ? '商店尚未确认这笔购买，暂未解锁；稍后会自动重试。' : '暂时无法核验购买，请检查网络后重新打开 App。',
            ),
          );
          return;
        }
        await _saveProCacheBestEffort(true);
        _emit(
          _status.copyWith(
            isPro: true,
            isPurchasing: false,
            message: update.state == StorePurchaseState.restored ? '永久版已恢复。' : '永久版已解锁，谢谢支持！',
          ),
        );
        try {
          await update.complete?.call();
          await _purchases.completePendingEntitlementPurchases();
        } catch (_) {
          _emit(_status.copyWith(message: '永久版有效，订单确认将在下次启动时重试。'));
        }
      case StorePurchaseState.pending:
        _emit(_status.copyWith(isPurchasing: true, message: '正在等待商店确认付款…'));
      case StorePurchaseState.canceled:
        _emit(_status.copyWith(isPurchasing: false, message: '购买已取消。'));
      case StorePurchaseState.error:
        _emit(
          _status.copyWith(
            isPurchasing: false,
            message: update.message ?? '购买没有完成，请稍后重试。',
          ),
        );
    }
  }

  Future<bool?> _verifyCurrentPurchase() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _purchases.refreshEntitlement();
      } catch (_) {
        return null;
      }
      if (_purchases.ownsLifetime == true) return true;
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
      }
    }
    return _purchases.ownsLifetime;
  }

  Future<void> _saveProCacheBestEffort(bool value) async {
    try {
      await _storage.saveProCache(value);
    } catch (_) {
      // Store ownership is authoritative; a cache failure must not lose a sale.
    }
  }

  Future<void> _completeRecoveredPurchases() async {
    try {
      await _purchases.completePendingEntitlementPurchases();
    } catch (_) {
      _emit(_status.copyWith(message: '永久版有效，订单确认将在下次启动时重试。'));
    }
  }

  Future<void> _enqueueStoreOperation(Future<void> Function() operation) {
    final next = _storeOperations.then<void>((_) async {
      if (!_disposed) await operation();
    });
    _storeOperations = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }

  void _emit(AccessStatus value) {
    _status = value;
    if (!_controller.isClosed) _controller.add(value);
  }

  String _messageFor(Object error) =>
      error is StateError ? error.message.toString() : '商店连接失败，请检查网络后重试。';

  @override
  void dispose() {
    _disposed = true;
    _purchaseSubscription?.cancel();
    _purchases.dispose();
    _controller.close();
  }
}
