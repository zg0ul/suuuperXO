import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/ads/application/ad_revenue_reporter.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/ad_revenue.dart';

import '../store/fake_store.dart';
import 'fake_ad_plugin.dart';

class _Response extends Fake implements ResponseInfo {
  _Response(this.responseId);
  @override
  final String responseId;
  @override
  String get mediationAdapterClassName => 'GADMAdapterGoogleAdMobAds';
  @override
  AdapterResponseInfo? get loadedAdapterResponseInfo => null;
}

class _Ad extends Fake implements Ad {
  @override
  String get adUnitId => 'unit';
  @override
  ResponseInfo? responseInfo = _Response('view-1');
}

void main() {
  test('a paid event keeps its amount, currency, accuracy and ad view', () {
    final store = FakeStore();
    final container = ProviderContainer(overrides: [storeRepositoryProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final report = container.read(adRevenueReporterProvider(AdPlacement.banner));
    for (final precision in PrecisionType.values) {
      report(_Ad(), 1234.6, precision, 'EUR');
    }
    final first = store.adRevenue.first;
    expect(
      (first.adUnitId, first.impressionId, first.network, first.micros, first.currency),
      ('unit', 'view-1', 'GADMAdapterGoogleAdMobAds', 1235, 'EUR'),
    );
    expect(store.adRevenue.map((r) => r.accuracy), [
      AdRevenueAccuracy.unknown,
      AdRevenueAccuracy.estimated,
      AdRevenueAccuracy.publisherDefined,
      AdRevenueAccuracy.exact,
    ]);
  });

  test('a banner that refreshed reports the ad now showing, not the first one', () {
    final store = FakeStore();
    final container = ProviderContainer(overrides: [storeRepositoryProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final report = container.read(adRevenueReporterProvider(AdPlacement.banner));
    final ad = _Ad();
    report(ad, 1, PrecisionType.precise, 'USD');
    ad.responseInfo = _Response('view-2');
    report(ad, 1, PrecisionType.precise, 'USD');
    expect(store.adRevenue.map((r) => r.impressionId), ['view-1', 'view-2']);
  });

  testWidgets('the banner reports what it earned', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final plugin = FakeAdPlugin(tester);
    final store = FakeStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeRepositoryProvider.overrideWithValue(store),
          bannerAdsReadyProvider.overrideWith((ref) async => true),
          bannerUnitIdProvider.overrideWithValue('unit'),
        ],
        child: const MaterialApp(
          home: AdBannerFrame(placement: BannerPlacement.top, child: SizedBox.expand()),
        ),
      ),
    );
    await tester.pump();
    await plugin.loaded(plugin.loads.single);
    await tester.pump();
    await plugin.paid(plugin.loads.single, micros: 500);
    final revenue = store.adRevenue.single;
    expect((revenue.fullScreen, revenue.placement, revenue.micros), (false, 'app_banner', 500));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the ad between matches reports what it earned', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final plugin = FakeAdPlugin(tester);
    final store = FakeStore();
    final container = ProviderContainer(overrides: [storeRepositoryProvider.overrideWithValue(store)]);
    addTearDown(container.dispose);
    final loading = container.read(adGatewayProvider).loadInterstitial('unit');
    await tester.pump();
    await plugin.loaded(plugin.loads.single);
    expect(await loading, isNotNull);
    await plugin.paid(plugin.loads.single, micros: 9000);
    final revenue = store.adRevenue.single;
    expect((revenue.fullScreen, revenue.placement, revenue.micros), (true, 'match_break', 9000));
    debugDefaultTargetPlatformOverride = null;
  });
}
