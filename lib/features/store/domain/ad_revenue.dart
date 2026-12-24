/// How sure the ad network is about an [AdRevenue] amount.
enum AdRevenueAccuracy { exact, publisherDefined, estimated, unknown }

/// What one ad view earned, as the ad network reported it.
class AdRevenue {
  const AdRevenue({
    required this.fullScreen,
    required this.placement,
    required this.adUnitId,
    required this.impressionId,
    required this.network,
    required this.micros,
    required this.currency,
    required this.accuracy,
  });

  /// An interstitial. False for a banner.
  final bool fullScreen;

  /// Where in the app the ad was. A stable name: reports group by it.
  final String placement;
  final String adUnitId;

  /// The network's id for this ad view. Empty when it gave none.
  final String impressionId;
  final String? network;

  /// Millionths of one unit of [currency].
  final int micros;

  /// ISO 4217 code.
  final String currency;
  final AdRevenueAccuracy accuracy;
}
