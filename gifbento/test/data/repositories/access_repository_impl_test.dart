import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/data/repositories/access_repository_impl.dart';
import 'package:gifbento/data/services/purchase_service.dart';
import 'package:gifbento/data/services/usage_storage.dart';
import 'package:gifbento/domain/models/weekly_usage.dart';

void main() {
  test('shares five weekly saves and blocks the sixth', () async {
    final repository = AccessRepositoryImpl(
      _MemoryUsageStorage(),
      _FakePurchaseService(),
      now: () => DateTime(2026, 9, 8),
    );
    addTearDown(repository.dispose);
    await repository.initialize();

    for (var index = 0; index < 5; index++) {
      expect(await repository.canSaveNow(), isTrue);
      expect(await repository.recordSuccessfulSave(), isTrue);
    }

    expect(repository.status.remainingFreeUses, 0);
    expect(await repository.canSaveNow(), isFalse);
    expect(await repository.recordSuccessfulSave(), isFalse);
  });

  test('a verified lifetime purchase removes the weekly limit', () async {
    final purchases = _FakePurchaseService();
    final repository = AccessRepositoryImpl(
      _MemoryUsageStorage(used: 5),
      purchases,
      now: () => DateTime(2026, 9, 8),
    );
    addTearDown(repository.dispose);
    await repository.initialize();

    expect(await repository.canSaveNow(), isFalse);
    purchases.verifyLifetimePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(repository.status.isPro, isTrue);
    expect(await repository.canSaveNow(), isTrue);
  });

  test('store ownership restores access and is persisted before acknowledgement', () async {
    final events = <String>[];
    final storage = _MemoryUsageStorage(events: events);
    final purchases = _FakePurchaseService(events: events)..storeOwnsLifetime = true;
    final repository = AccessRepositoryImpl(storage, purchases);
    addTearDown(repository.dispose);

    await repository.initialize();

    expect(repository.status.isPro, isTrue);
    expect(events, containsAllInOrder(['cache:true', 'completeRecovered']));
  });

  test('an authoritative missing purchase revokes a stale local entitlement', () async {
    final storage = _MemoryUsageStorage()..pro = true;
    final purchases = _FakePurchaseService()..storeOwnsLifetime = false;
    final repository = AccessRepositoryImpl(storage, purchases);
    addTearDown(repository.dispose);

    await repository.initialize();

    expect(repository.status.isPro, isFalse);
    expect(storage.pro, isFalse);
  });

  test('a live purchase is persisted before the order is acknowledged', () async {
    final events = <String>[];
    final purchases = _FakePurchaseService(events: events);
    final repository = AccessRepositoryImpl(
      _MemoryUsageStorage(events: events),
      purchases,
    );
    addTearDown(repository.dispose);
    await repository.initialize();
    events.clear();

    purchases.verifyLifetimePurchase(onComplete: () async => events.add('completeLive'));
    await Future<void>.delayed(Duration.zero);

    expect(events.take(2), ['cache:true', 'completeLive']);
    expect(repository.status.isPro, isTrue);
  });

  test('refresh revokes access after the store reports a refund', () async {
    final storage = _MemoryUsageStorage()..pro = true;
    final purchases = _FakePurchaseService()..storeOwnsLifetime = true;
    final repository = AccessRepositoryImpl(storage, purchases);
    addTearDown(repository.dispose);
    await repository.initialize();

    purchases.storeOwnsLifetime = false;
    await repository.refreshEntitlement();

    expect(repository.status.isPro, isFalse);
    expect(storage.pro, isFalse);
    expect(repository.status.message, contains('退款或撤销'));
  });

  test('does not unlock when a purchase event cannot be confirmed by the store', () async {
    final completed = <String>[];
    final purchases = _FakePurchaseService()..storeOwnsLifetime = false;
    final repository = AccessRepositoryImpl(_MemoryUsageStorage(), purchases);
    addTearDown(repository.dispose);
    await repository.initialize();

    purchases.verifyLifetimePurchase(
      updateStoreOwnership: false,
      onComplete: () async => completed.add('complete'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));

    expect(repository.status.isPro, isFalse);
    expect(completed, isEmpty);
    expect(repository.status.message, contains('尚未确认'));
  });

  test('recovers when the store purchase sheet fails to launch', () async {
    final purchases = _FakePurchaseService()..buyLaunchResult = false;
    final repository = AccessRepositoryImpl(_MemoryUsageStorage(), purchases);
    addTearDown(repository.dispose);
    await repository.initialize();

    await repository.purchaseLifetime();

    expect(repository.status.isPurchasing, isFalse);
    expect(repository.status.message, contains('未能打开'));
  });
}

class _MemoryUsageStorage implements UsageStorage {
  _MemoryUsageStorage({int used = 0, this.events})
    : usage = WeeklyUsage(weekStartedOn: DateTime(2026, 9, 7), used: used);

  WeeklyUsage usage;
  bool pro = false;
  final List<String>? events;

  @override
  Future<WeeklyUsage> load(DateTime now) async => usage.rolledOver(now);

  @override
  Future<bool> loadProCache() async => pro;

  @override
  Future<void> save(WeeklyUsage value) async => usage = value;

  @override
  Future<void> saveProCache(bool value) async {
    pro = value;
    events?.add('cache:$value');
  }
}

class _FakePurchaseService implements PurchaseService {
  _FakePurchaseService({this.events});

  final controller = StreamController<StorePurchaseUpdate>.broadcast();
  final List<String>? events;
  bool? storeOwnsLifetime;
  bool pending = false;
  bool buyLaunchResult = true;

  @override
  bool get isAvailable => true;

  @override
  bool get hasPendingPurchase => pending;

  @override
  bool? get ownsLifetime => storeOwnsLifetime;

  @override
  String? get localizedPrice => r'$6.99';

  @override
  Stream<StorePurchaseUpdate> get updates => controller.stream;

  @override
  Future<bool> buyLifetime() async => buyLaunchResult;

  @override
  Future<void> completePendingEntitlementPurchases() async {
    events?.add('completeRecovered');
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> refreshEntitlement() async {}

  @override
  Future<void> restorePurchases() async {}

  void verifyLifetimePurchase({
    Future<void> Function()? onComplete,
    bool updateStoreOwnership = true,
  }) {
    if (updateStoreOwnership) storeOwnsLifetime = true;
    controller.add(
      StorePurchaseUpdate(
        productId: lifetimeProductId,
        state: StorePurchaseState.purchased,
        complete: onComplete,
      ),
    );
  }

  @override
  void dispose() => controller.close();
}
