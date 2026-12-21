import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/store/application/purchase_controller.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

import '../store/fake_store.dart';

class _Gateway implements AdGateway {
  int initialized = 0;
  int optionsChecked = 0;

  @override
  Future<bool> initialize() async {
    initialized++;
    return true;
  }

  @override
  Future<LoadedInterstitial?> loadInterstitial(String unitId) async => null;

  @override
  Future<bool> privacyOptionsRequired() async {
    optionsChecked++;
    return true;
  }

  @override
  Future<bool> showPrivacyOptions() async => true;
}

Future<({ProviderContainer container, _Gateway gateway, FakeStore store})> _make({
  Set<String> owned = const {},
  Completer<void>? holdEntitlements,
}) async {
  SharedPreferences.setMockInitialValues({});
  final gateway = _Gateway();
  final store = FakeStore(owned: owned)..holdEntitlements = holdEntitlements;
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      storeRepositoryProvider.overrideWithValue(store),
      adGatewayProvider.overrideWithValue(gateway),
      adConfigProvider.overrideWithValue(const AdConfig(interstitialUnitId: 'i', bannerUnitId: 'b')),
    ],
  );
  addTearDown(container.dispose);
  container.listen(storeEntitlementsProvider, (_, _) {});
  if (holdEntitlements == null) await container.read(storeEntitlementsProvider.notifier).ready;
  return (container: container, gateway: gateway, store: store);
}

void main() {
  test('ads are removed exactly when the player owns no_ads', () async {
    final (:container, gateway: _, store: _) = await _make();
    expect(container.read(adsRemovedProvider), isFalse);
    final owned = await _make(owned: {StoreIds.noAds});
    expect(owned.container.read(adsRemovedProvider), isTrue);
    final pack = await _make(owned: {StoreIds.supporterPack});
    expect(
      pack.container.read(adsRemovedProvider),
      isFalse,
      reason: 'the store maps the pack to no_ads, not the ads code',
    );
  });

  test('buying Remove Ads takes the banner down without a restart, and keeps the controller', () async {
    final (:container, gateway: _, store: _) = await _make();
    container.listen(bannerAdsReadyProvider, (_, _) {});
    expect(await container.read(bannerAdsReadyProvider.future), isTrue);
    final controller = container.read(interstitialControllerProvider);

    await container.read(purchaseControllerProvider.notifier).buy(StoreProduct.removeAds);
    await container.pump();

    expect(await container.read(bannerAdsReadyProvider.future), isFalse);
    expect(
      container.read(interstitialControllerProvider),
      same(controller),
      reason: 'rebuilding it would reset the match counters',
    );
  });

  test('the Supporter Pack removes ads too', () async {
    final (:container, gateway: _, store: _) = await _make();
    container.listen(bannerAdsReadyProvider, (_, _) {});
    expect(await container.read(bannerAdsReadyProvider.future), isTrue);
    await container.read(purchaseControllerProvider.notifier).buy(StoreProduct.supporterPack);
    await container.pump();
    expect(await container.read(bannerAdsReadyProvider.future), isFalse);
  });

  test('owned at launch: AdMob is never initialized, so no consent form and no tracking prompt', () async {
    final (:container, :gateway, store: _) = await _make(owned: {StoreIds.noAds});
    final controller = container.read(interstitialControllerProvider);
    await controller.init();
    expect(gateway.initialized, 0);
    expect(controller.adsAllowed, isFalse);
    expect(await container.read(bannerAdsReadyProvider.future), isFalse);
    expect(gateway.initialized, 0);
  });

  test('owned at launch: Settings has no Ad privacy choices row', () async {
    final (:container, :gateway, store: _) = await _make(owned: {StoreIds.noAds});
    expect(await container.read(interstitialControllerProvider).privacyOptionsRequired(), isFalse);
    expect(await container.read(adPrivacyOptionsRequiredProvider.future), isFalse);
    expect(gateway.optionsChecked, 0);
    expect(gateway.initialized, 0);
  });

  test('AdMob waits until ownership is known, so a payer never sees the consent form at launch', () async {
    final hold = Completer<void>();
    final (:container, :gateway, store: _) = await _make(owned: {StoreIds.noAds}, holdEntitlements: hold);
    container
      ..listen(bannerAdsReadyProvider, (_, _) {})
      ..listen(adPrivacyOptionsRequiredProvider, (_, _) {});
    final init = container.read(interstitialControllerProvider).init();
    await pumpEventQueue();
    expect(gateway.initialized, 0);

    hold.complete();
    await init;
    expect(await container.read(bannerAdsReadyProvider.future), isFalse);
    expect(await container.read(adPrivacyOptionsRequiredProvider.future), isFalse);
    expect(gateway.initialized, 0);
    expect(gateway.optionsChecked, 0);
  });

  test('ownership that cannot be read starts no ads, and they start once it can', () async {
    final (:container, :gateway, :store) = await _make(holdEntitlements: Completer<void>()..complete());
    store.entitlementsError = Exception('down');
    final controller = container.read(interstitialControllerProvider);
    await controller.init();
    expect(gateway.initialized, 0);
    store.entitlementsError = null;
    await controller.init();
    expect(gateway.initialized, 1);
  });

  test('not owned: AdMob starts as before', () async {
    final (:container, :gateway, store: _) = await _make();
    await container.read(interstitialControllerProvider).init();
    expect(gateway.initialized, 1);
    expect(await container.read(adPrivacyOptionsRequiredProvider.future), isTrue);
  });

  test('buying later removes the privacy row too', () async {
    final (:container, gateway: _, store: _) = await _make();
    container.listen(adPrivacyOptionsRequiredProvider, (_, _) {});
    expect(await container.read(adPrivacyOptionsRequiredProvider.future), isTrue);
    await container.read(purchaseControllerProvider.notifier).buy(StoreProduct.removeAds);
    await container.pump();
    expect(await container.read(adPrivacyOptionsRequiredProvider.future), isFalse);
  });
}
