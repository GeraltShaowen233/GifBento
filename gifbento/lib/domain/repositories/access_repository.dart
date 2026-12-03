import '../models/access_status.dart';

abstract interface class AccessRepository {
  AccessStatus get status;
  Stream<AccessStatus> get statusChanges;

  Future<void> initialize();
  Future<void> refreshEntitlement();
  Future<bool> canSaveNow();
  Future<bool> recordSuccessfulSave();
  Future<void> purchaseLifetime();
  Future<void> restorePurchases();
  void dispose();
}
