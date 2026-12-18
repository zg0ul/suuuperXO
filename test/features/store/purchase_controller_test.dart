import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/store/application/purchase_controller.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

import '../../support/recording_analytics.dart';
import 'fake_store.dart';

Future<({ProviderContainer container, RecordingAnalytics analytics})> _make(FakeStore store) async {
  SharedPreferences.setMockInitialValues({});
  final analytics = RecordingAnalytics();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      storeRepositoryProvider.overrideWithValue(store),
      appAnalyticsProvider.overrideWithValue(analytics),
    ],
  );
  addTearDown(container.dispose);
  // Keeps the entitlement notifier listening to the store, as the app does.
  container.listen(storeEntitlementsProvider, (_, _) {});
  return (container: container, analytics: analytics);
}

void main() {
  PurchaseController controller(ProviderContainer c) => c.read(purchaseControllerProvider.notifier);

  /// The store's entitlement stream delivers a microtask after the call returns.
  Future<void> delivered() => Future<void>.delayed(Duration.zero);

  test('a purchase grants the entitlement, logs it, and leaves nothing busy', () async {
    final (:container, :analytics) = await _make(FakeStore());
    final outcome = await controller(container).buy(StoreProduct.removeAds);
    await delivered();
    expect(outcome, isA<PurchaseSucceeded>());
    expect(container.read(storeEntitlementsProvider), contains(StoreIds.noAds));
    expect(container.read(purchaseControllerProvider).busy, isFalse);
    expect(container.read(purchaseControllerProvider).failed, isNull);
    expect(analytics.events, ['purchase_started remove_ads', 'purchase_completed remove_ads']);
  });

  test('the Supporter Pack grants both entitlements', () async {
    final (:container, analytics: _) = await _make(FakeStore());
    await controller(container).buy(StoreProduct.supporterPack);
    await delivered();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds, StoreIds.supporterPack});
  });

  test('cancelling is not an error: nothing is logged as a failure or shown', () async {
    final store = FakeStore()..nextBuy = const PurchaseCancelled();
    final (:container, :analytics) = await _make(store);
    await controller(container).buy(StoreProduct.removeAds);
    final state = container.read(purchaseControllerProvider);
    expect(state.failed, isNull);
    expect(state.pending, isEmpty);
    expect(state.busy, isFalse);
    expect(container.read(storeEntitlementsProvider), isEmpty);
    expect(analytics.events, ['purchase_started remove_ads']);
  });

  test('Ask to Buy waits, then the approval arrives on its own', () async {
    final store = FakeStore()..nextBuy = const PurchasePending();
    final (:container, :analytics) = await _make(store);
    await controller(container).buy(StoreProduct.removeAds);
    expect(container.read(purchaseControllerProvider).pending, {StoreProduct.removeAds});
    expect(container.read(storeEntitlementsProvider), isEmpty);
    expect(analytics.events, ['purchase_started remove_ads']);

    store.push({StoreIds.noAds});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
    expect(container.read(purchaseControllerProvider).pending, isEmpty, reason: 'the approval ends the waiting');
  });

  test('Ask to Buy that is declined can be tried again, and a purchase ends the waiting', () async {
    final store = FakeStore()..nextBuy = const PurchasePending();
    final (:container, analytics: _) = await _make(store);
    await controller(container).buy(StoreProduct.removeAds);
    expect(container.read(purchaseControllerProvider).pending, {StoreProduct.removeAds});

    store.nextBuy = const PurchaseSucceeded();
    expect(await controller(container).buy(StoreProduct.removeAds), isA<PurchaseSucceeded>());
    await delivered();
    expect(container.read(purchaseControllerProvider).pending, isEmpty);
    expect(store.bought, [StoreProduct.removeAds, StoreProduct.removeAds]);
  });

  test('a failure is remembered for the card and logged with its reason', () async {
    final store = FakeStore()..nextBuy = const PurchaseFailed('networkError');
    final (:container, :analytics) = await _make(store);
    await controller(container).buy(StoreProduct.supporterPack);
    expect(container.read(purchaseControllerProvider).failed, StoreProduct.supporterPack);
    expect(analytics.events, ['purchase_started supporter_pack', 'purchase_failed supporter_pack networkError']);

    store.nextBuy = const PurchaseSucceeded();
    await controller(container).buy(StoreProduct.supporterPack);
    expect(container.read(purchaseControllerProvider).failed, isNull, reason: 'a new attempt clears the old error');
  });

  test('a store that is gone is a failure too', () async {
    final store = FakeStore()..nextBuy = const StoreUnavailable();
    final (:container, :analytics) = await _make(store);
    await controller(container).buy(StoreProduct.removeAds);
    expect(container.read(purchaseControllerProvider).failed, StoreProduct.removeAds);
    expect(analytics.events.last, 'purchase_failed remove_ads store_unavailable');
  });

  test('a second tap while the first purchase is open does nothing', () async {
    final store = FakeStore()..holdBuy = Completer<void>();
    final (:container, analytics: _) = await _make(store);
    final first = controller(container).buy(StoreProduct.removeAds);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(purchaseControllerProvider).buying, StoreProduct.removeAds);
    expect(await controller(container).buy(StoreProduct.supporterPack), isNull);
    expect(await controller(container).restore(), isNull);
    store.holdBuy!.complete();
    await first;
    expect(store.bought, [StoreProduct.removeAds]);
  });

  test('restore with purchases brings them back', () async {
    final store = FakeStore()
      ..nextRestore = RestoreOutcome.restored
      ..restorable = {StoreIds.noAds};
    final (:container, :analytics) = await _make(store);
    expect(await controller(container).restore(), RestoreOutcome.restored);
    await delivered();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
    expect(analytics.events, ['restore_completed true']);
  });

  test('restore with nothing to restore says so and changes nothing', () async {
    final (:container, :analytics) = await _make(FakeStore());
    expect(await controller(container).restore(), RestoreOutcome.nothingToRestore);
    expect(container.read(storeEntitlementsProvider), isEmpty);
    expect(analytics.events, ['restore_completed false']);
  });

  test('restore that finds nothing takes away what a refund already removed', () async {
    final store = FakeStore(owned: {StoreIds.noAds})..restorable = const {};
    final (:container, analytics: _) = await _make(store);
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});

    expect(await controller(container).restore(), RestoreOutcome.nothingToRestore);
    await delivered();
    expect(container.read(storeEntitlementsProvider), isEmpty, reason: 'restore reports the store, not a merge');
  });

  test('a failed restore is not counted as a completed one', () async {
    final store = FakeStore()..nextRestore = RestoreOutcome.failed;
    final (:container, :analytics) = await _make(store);
    expect(await controller(container).restore(), RestoreOutcome.failed);
    expect(analytics.events, isEmpty);
  });

  test('the store being shown is logged once per view', () async {
    final (:container, :analytics) = await _make(FakeStore());
    controller(container).viewed();
    expect(analytics.events, ['store_viewed']);
  });
}
