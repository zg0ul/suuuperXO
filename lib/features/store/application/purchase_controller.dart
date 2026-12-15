import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

/// What the store cards show while a purchase or restore is under way.
class PurchaseState {
  const PurchaseState({this.buying, this.restoring = false, this.pending = const {}, this.failed});

  /// The product whose purchase sheet is open.
  final StoreProduct? buying;
  final bool restoring;

  /// Waiting for someone else's approval (Ask to Buy). The note stays until the entitlement arrives or another
  /// purchase ends it; Buy stays usable meanwhile, because a declined request never reports back.
  final Set<StoreProduct> pending;

  /// The product whose last attempt failed. Cancelling is not a failure.
  final StoreProduct? failed;

  bool get busy => buying != null || restoring;
}

final purchaseControllerProvider = NotifierProvider<PurchaseController, PurchaseState>(PurchaseController.new);

class PurchaseController extends Notifier<PurchaseState> {
  @override
  PurchaseState build() {
    // An entitlement arriving (an approval, a restore) ends the waiting for that product.
    ref.listen(storeEntitlementsProvider, (_, owned) {
      final waiting = state.pending.where((p) => !owned.contains(p.entitlement)).toSet();
      if (waiting.length == state.pending.length) return;
      state = PurchaseState(buying: state.buying, restoring: state.restoring, pending: waiting, failed: state.failed);
    });
    return const PurchaseState();
  }

  void viewed() => ref.read(appAnalyticsProvider).storeViewed();

  /// Null when another purchase or restore is already running (a double tap).
  Future<PurchaseOutcome?> buy(StoreProduct product) async {
    if (state.busy) return null;
    final analytics = ref.read(appAnalyticsProvider);
    state = PurchaseState(buying: product, pending: state.pending);
    analytics.purchaseStarted(product: product.analyticsId);
    final outcome = await ref.read(storeRepositoryProvider).buy(product);
    var pending = state.pending;
    StoreProduct? failed;
    switch (outcome) {
      case PurchaseSucceeded():
        analytics.purchaseCompleted(product: product.analyticsId);
        pending = {...pending}..remove(product);
      case PurchasePending():
        pending = {...pending, product};
      case PurchaseFailed(:final reason):
        analytics.purchaseFailed(product: product.analyticsId, reason: reason);
        failed = product;
      case StoreUnavailable():
        analytics.purchaseFailed(product: product.analyticsId, reason: 'store_unavailable');
        failed = product;
      case PurchaseCancelled():
        break;
    }
    state = PurchaseState(pending: pending, failed: failed);
    return outcome;
  }

  /// Null when another purchase or restore is already running.
  Future<RestoreOutcome?> restore() async {
    if (state.busy) return null;
    state = PurchaseState(restoring: true, pending: state.pending);
    final outcome = await ref.read(storeRepositoryProvider).restore();
    if (outcome == RestoreOutcome.restored || outcome == RestoreOutcome.nothingToRestore) {
      ref.read(appAnalyticsProvider).restoreCompleted(restored: outcome == RestoreOutcome.restored);
    }
    state = PurchaseState(pending: state.pending);
    return outcome;
  }
}
