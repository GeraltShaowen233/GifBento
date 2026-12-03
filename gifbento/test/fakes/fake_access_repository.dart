import 'dart:async';

import 'package:gifbento/domain/models/access_status.dart';
import 'package:gifbento/domain/repositories/access_repository.dart';

class FakeAccessRepository implements AccessRepository {
  final _controller = StreamController<AccessStatus>.broadcast();
  AccessStatus _status = const AccessStatus(isLoading: false, isStoreAvailable: true);

  @override
  AccessStatus get status => _status;

  @override
  Stream<AccessStatus> get statusChanges => _controller.stream;

  @override
  Future<void> initialize() async {
    _controller.add(_status);
  }

  @override
  Future<void> refreshEntitlement() async {}

  @override
  Future<bool> canSaveNow() async => _status.canSave;

  @override
  Future<void> purchaseLifetime() async {
    _status = _status.copyWith(isPro: true);
    _controller.add(_status);
  }

  @override
  Future<bool> recordSuccessfulSave() async {
    if (!_status.canSave) return false;
    if (!_status.isPro) {
      _status = _status.copyWith(usedThisWeek: _status.usedThisWeek + 1);
      _controller.add(_status);
    }
    return true;
  }

  @override
  Future<void> restorePurchases() => purchaseLifetime();

  @override
  void dispose() {
    _controller.close();
  }
}
