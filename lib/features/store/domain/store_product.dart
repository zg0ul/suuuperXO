import 'package:suuuperxo/features/store/domain/store_ids.dart';

/// The two things the store sells, both one-time purchases.
enum StoreProduct {
  removeAds(
    productId: StoreIds.removeAdsProduct,
    package: StoreIds.removeAdsPackage,
    entitlement: StoreIds.noAds,
    analyticsId: 'remove_ads',
  ),
  supporterPack(
    productId: StoreIds.supporterPackProduct,
    package: StoreIds.supporterPackPackage,
    entitlement: StoreIds.supporterPack,
    analyticsId: 'supporter_pack',
  );

  const StoreProduct({
    required this.productId,
    required this.package,
    required this.entitlement,
    required this.analyticsId,
  });

  /// The id Apple signs into the purchase.
  final String productId;

  /// The package inside the RevenueCat offering [StoreIds.offering].
  final String package;

  /// The entitlement that shows it is owned.
  final String entitlement;

  /// Everything owning it unlocks. Keep in step with the RevenueCat dashboard, which the Test Store answers from.
  Set<String> get grants => {entitlement, StoreIds.noAds};

  /// Stable name in analytics events.
  final String analyticsId;
}

/// A product as the store lists it. [priceString] is already formatted for the player's store and currency, so the
/// app never shows a price it made up.
class StoreOffer {
  const StoreOffer({required this.product, required this.priceString});

  final StoreProduct product;
  final String priceString;
}

/// What the Supporter Pack unlocks: the catalog items whose unlock is `Purchase(StoreIds.supporterPack)`. A test keeps
/// this list and the catalog in step.
const supporterPackItemIds = [
  'character.crown',
  'board.aurora',
  'board.synthwave',
  'symbol.gilded',
  'place.sparkle',
  'victory.fireworks',
];
