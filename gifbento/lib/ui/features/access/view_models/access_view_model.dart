import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../domain/models/access_status.dart';
import '../../../../domain/repositories/access_repository.dart';

class AccessViewModel extends ChangeNotifier with WidgetsBindingObserver {
  AccessViewModel(this._repository) : _status = _repository.status {
    WidgetsBinding.instance.addObserver(this);
    _subscription = _repository.statusChanges.listen((value) {
      _status = value;
      notifyListeners();
    });
  }

  final AccessRepository _repository;
  late final StreamSubscription<AccessStatus> _subscription;
  AccessStatus _status;

  AccessStatus get status => _status;

  Future<void> initialize() => _repository.initialize();
  Future<void> refreshEntitlement() => _repository.refreshEntitlement();
  Future<bool> canSaveNow() => _repository.canSaveNow();
  Future<bool> recordSuccessfulSave() => _repository.recordSuccessfulSave();
  Future<void> purchaseLifetime() => _repository.purchaseLifetime();
  Future<void> restorePurchases() => _repository.restorePurchases();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshEntitlement());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription.cancel();
    _repository.dispose();
    super.dispose();
  }
}
