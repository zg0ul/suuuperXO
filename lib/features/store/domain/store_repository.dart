import 'package:suuuperxo/features/store/domain/ad_revenue.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

/// The app's view of the store. Everything above it knows only entitlement ids (see `StoreIds`), never a vendor.
abstract interface class StoreRepository {
  /// Whether this build has a store at all. False hides every purchase surface.
  bool get available;

  /// The entitlements the player holds now. Starts the store on first use; throws when it cannot be reached.
  Future<Set<String>> entitlements();

  /// Every later change: a purchase, a restore, an approved Ask to Buy, a refund.
  Stream<Set<String>> get entitlementChanges;

  /// Products and their store-formatted prices. Throws [StoreOffersException] when they cannot be listed.
  Future<List<StoreOffer>> offers();

  /// Never throws: every failure is a [PurchaseOutcome].
  Future<PurchaseOutcome> buy(StoreProduct product);

  /// Never throws: every failure is a [RestoreOutcome].
  Future<RestoreOutcome> restore();

  /// The id this install's purchases are recorded under, which a player sends when they need help with one. Null when
  /// there is none. Never throws.
  Future<String?> supportId();

  /// Adds what an ad earned to the same reports as the purchases. Never throws: a lost report costs the player nothing.
  Future<void> recordAdRevenue(AdRevenue revenue);
}
