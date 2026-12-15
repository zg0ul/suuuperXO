/// Store product and entitlement ids. The same strings are configured in App Store Connect and RevenueCat: never
/// rename or reuse one.
abstract final class StoreIds {
  static const removeAdsProduct = 'com.zg0ul.suuuperxo.remove_ads';
  static const supporterPackProduct = 'com.zg0ul.suuuperxo.supporter_pack';

  /// RevenueCat entitlements. Remove Ads grants [noAds]; the Supporter Pack grants both.
  static const noAds = 'no_ads';
  static const supporterPack = 'supporter_pack';

  /// RevenueCat offering and its packages.
  static const offering = 'default';
  static const removeAdsPackage = 'remove_ads';
  static const supporterPackPackage = 'supporter_pack';
}
