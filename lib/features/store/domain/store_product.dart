import 'package:suuuperxo/features/store/domain/store_ids.dart';

/// The two things the store sells, both one-time purchases.
enum StoreProduct {
  removeAds(package: StoreIds.removeAdsPackage, entitlement: StoreIds.noAds, analyticsId: 'remove_ads'),
  supporterPack(
    package: StoreIds.supporterPackPackage,
    entitlement: StoreIds.supporterPack,
    analyticsId: 'supporter_pack',
  );

  const StoreProduct({required this.package, required this.entitlement, required this.analyticsId});

  /// The package inside the RevenueCat offering [StoreIds.offering].
  final String package;

  /// What owning it grants. The Supporter Pack also grants [StoreIds.noAds], configured in RevenueCat.
  final String entitlement;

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
