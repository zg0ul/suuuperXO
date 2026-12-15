/// How a purchase attempt ended. Cancelling is a choice, not an error, so the UI says nothing about it.
sealed class PurchaseOutcome {
  const PurchaseOutcome();
}

final class PurchaseSucceeded extends PurchaseOutcome {
  const PurchaseSucceeded();
}

final class PurchaseCancelled extends PurchaseOutcome {
  const PurchaseCancelled();
}

/// Ask to Buy or another deferred approval: the entitlement arrives later, through the entitlement stream.
final class PurchasePending extends PurchaseOutcome {
  const PurchasePending();
}

final class PurchaseFailed extends PurchaseOutcome {
  /// A short stable code for analytics, never a store message.
  const PurchaseFailed(this.reason);
  final String reason;
}

/// This build has no store, or the store could not be reached to start.
final class StoreUnavailable extends PurchaseOutcome {
  const StoreUnavailable();
}

enum RestoreOutcome {
  /// The store reported at least one entitlement.
  restored,
  nothingToRestore,
  failed,
  unavailable,
}

/// Thrown by [StoreRepository.offers] when the offers cannot be listed (offline, store down, misconfigured).
class StoreOffersException implements Exception {
  const StoreOffersException(this.message);
  final String message;
  @override
  String toString() => 'StoreOffersException: $message';
}
