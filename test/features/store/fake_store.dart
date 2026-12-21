import 'dart:async';

import 'package:suuuperxo/features/store/domain/ad_revenue.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/domain/store_repository.dart';

/// A store with no platform behind it. Set what it owns and how the next call ends.
class FakeStore implements StoreRepository {
  FakeStore({
    this.owned = const {},
    this.available = true,
    this.offerList = const [
      StoreOffer(product: StoreProduct.removeAds, priceString: r'$2.99'),
      StoreOffer(product: StoreProduct.supporterPack, priceString: r'$5.99'),
    ],
  });

  Set<String> owned;
  List<StoreOffer>? offerList;

  /// What [buy] returns. A [PurchaseSucceeded] also grants the product, like the real store.
  PurchaseOutcome nextBuy = const PurchaseSucceeded();
  RestoreOutcome nextRestore = RestoreOutcome.nothingToRestore;

  /// What the store holds when [restore] asks. Null means what [owned] already says. Restore replaces [owned] with
  /// this, so a refund shows up as an entitlement that disappears.
  Set<String>? restorable;

  /// Completes [buy] when set, so a test can look at the screen mid-purchase.
  Completer<void>? holdBuy;

  /// Completes [offers] when set, so a test can look at the loading state.
  Completer<void>? holdOffers;
  Exception? entitlementsError;
  String? id = r'$RCAnonymousID:0123456789abcdef0123456789abcdef';
  int offerCalls = 0;
  int entitlementCalls = 0;

  /// Completes [entitlements] when set, so a test can look at the app before ownership is known.
  Completer<void>? holdEntitlements;
  final bought = <StoreProduct>[];
  final adRevenue = <AdRevenue>[];
  final _changes = StreamController<Set<String>>.broadcast();

  @override
  final bool available;

  @override
  Stream<Set<String>> get entitlementChanges => _changes.stream;

  /// A change that arrives on its own, such as an approved Ask to Buy.
  void push(Set<String> next) {
    owned = next;
    _changes.add(next);
  }

  @override
  Future<Set<String>> entitlements() async {
    entitlementCalls++;
    await holdEntitlements?.future;
    if (entitlementsError case final error?) throw error;
    return owned;
  }

  @override
  Future<List<StoreOffer>> offers() async {
    offerCalls++;
    await holdOffers?.future;
    final list = offerList;
    if (list == null) throw const StoreOffersException('offline');
    return list;
  }

  @override
  Future<PurchaseOutcome> buy(StoreProduct product) async {
    bought.add(product);
    await holdBuy?.future;
    if (nextBuy is PurchaseSucceeded) {
      push({...owned, ...product.grants});
    }
    return nextBuy;
  }

  @override
  Future<RestoreOutcome> restore() async {
    if (nextRestore != RestoreOutcome.failed && nextRestore != RestoreOutcome.unavailable) push(restorable ?? owned);
    return nextRestore;
  }

  @override
  Future<String?> supportId() async => id;

  @override
  Future<void> recordAdRevenue(AdRevenue revenue) async => adRevenue.add(revenue);
}
