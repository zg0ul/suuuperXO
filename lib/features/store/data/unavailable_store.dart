import 'package:suuuperxo/features/store/domain/ad_revenue.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/domain/store_repository.dart';

/// Used when the build has no store key: nothing is sold, and every call fails calmly.
class UnavailableStore implements StoreRepository {
  const UnavailableStore();

  @override
  bool get available => false;

  @override
  Future<Set<String>> entitlements() async => const {};

  @override
  Stream<Set<String>> get entitlementChanges => const Stream.empty();

  @override
  Future<List<StoreOffer>> offers() async => throw const StoreOffersException('This build has no store.');

  @override
  Future<PurchaseOutcome> buy(StoreProduct product) async => const StoreUnavailable();

  @override
  Future<RestoreOutcome> restore() async => RestoreOutcome.unavailable;

  @override
  Future<String?> supportId() async => null;

  @override
  Future<void> recordAdRevenue(AdRevenue revenue) async {}
}
