import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/ad_revenue.dart';

/// Where the app shows ads. [id] is what RevenueCat groups revenue by: never rename one.
enum AdPlacement {
  banner('app_banner'),
  matchBreak('match_break');

  const AdPlacement(this.id);
  final String id;
}

/// Hand this to an ad as its `onPaidEvent`. It sends what the ad earned to the store, so ad revenue and purchases are
/// added up in one place. AdMob calls it only while "Impression-level ad revenue" is on in the AdMob account.
final adRevenueReporterProvider = Provider.family<OnPaidEventCallback, AdPlacement>((ref, placement) {
  final store = ref.watch(storeRepositoryProvider);
  return (ad, micros, precision, currency) {
    final response = ad.responseInfo;
    unawaited(
      store.recordAdRevenue(
        AdRevenue(
          fullScreen: placement == AdPlacement.matchBreak,
          placement: placement.id,
          adUnitId: ad.adUnitId,
          impressionId: response?.responseId ?? '',
          network: response?.loadedAdapterResponseInfo?.adapterClassName ?? response?.mediationAdapterClassName,
          micros: micros.round(),
          currency: currency,
          accuracy: switch (precision) {
            PrecisionType.precise => AdRevenueAccuracy.exact,
            PrecisionType.publisherProvided => AdRevenueAccuracy.publisherDefined,
            PrecisionType.estimated => AdRevenueAccuracy.estimated,
            PrecisionType.unknown => AdRevenueAccuracy.unknown,
          },
        ),
      ),
    );
  };
});
