class AccessStatus {
  const AccessStatus({
    this.isLoading = true,
    this.isPro = false,
    this.usedThisWeek = 0,
    this.weeklyLimit = 5,
    this.isStoreAvailable = false,
    this.isPurchasing = false,
    this.localizedPrice,
    this.message,
  });

  final bool isLoading;
  final bool isPro;
  final int usedThisWeek;
  final int weeklyLimit;
  final bool isStoreAvailable;
  final bool isPurchasing;
  final String? localizedPrice;
  final String? message;

  int get remainingFreeUses => (weeklyLimit - usedThisWeek).clamp(0, weeklyLimit);
  bool get canSave => !isLoading && (isPro || remainingFreeUses > 0);

  AccessStatus copyWith({
    bool? isLoading,
    bool? isPro,
    int? usedThisWeek,
    bool? isStoreAvailable,
    bool? isPurchasing,
    String? localizedPrice,
    String? message,
    bool clearMessage = false,
  }) {
    return AccessStatus(
      isLoading: isLoading ?? this.isLoading,
      isPro: isPro ?? this.isPro,
      usedThisWeek: usedThisWeek ?? this.usedThisWeek,
      weeklyLimit: weeklyLimit,
      isStoreAvailable: isStoreAvailable ?? this.isStoreAvailable,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      localizedPrice: localizedPrice ?? this.localizedPrice,
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}
