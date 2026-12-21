import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';

import 'fake_store.dart';

Future<ProviderContainer> _make(FakeStore store, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      storeRepositoryProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  // Where builds up to 1.1.0 (9) kept an editable copy of what the player owned.
  const editedCopy = {
    'store.entitlements_v1': [StoreIds.noAds, StoreIds.supporterPack],
  };

  test('a list edited into the phone storage unlocks nothing, before or after the store answers', () async {
    final container = await _make(FakeStore(), prefs: editedCopy);
    expect(container.read(storeEntitlementsProvider), isEmpty);
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), isEmpty);
  });

  test('an edited list unlocks nothing when the store fails or the build has none', () async {
    for (final store in [FakeStore()..entitlementsError = Exception('down'), FakeStore(available: false)]) {
      final container = await _make(store, prefs: editedCopy);
      await container.read(storeEntitlementsProvider.notifier).ready;
      expect(container.read(storeEntitlementsProvider), isEmpty);
    }
  });

  test('ready completes once the store has answered, and asks only once', () async {
    final store = FakeStore(owned: {StoreIds.noAds, StoreIds.supporterPack});
    final container = await _make(store);
    final notifier = container.read(storeEntitlementsProvider.notifier);
    await Future.wait([notifier.ready, notifier.ready]);
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds, StoreIds.supporterPack});
    expect(store.entitlementCalls, 1);
  });

  test('a failed first answer is not "known", and is asked again', () async {
    final store = FakeStore(owned: {StoreIds.noAds})..entitlementsError = Exception('down');
    final notifier = (await _make(store)).read(storeEntitlementsProvider.notifier);
    expect(await notifier.ready, isFalse);
    store.entitlementsError = null;
    expect(await notifier.ready, isTrue);
  });

  test('changes pushed by the store (a purchase, an approved Ask to Buy) update state', () async {
    final store = FakeStore();
    final container = await _make(store);
    container.listen(storeEntitlementsProvider, (_, _) {});
    store.push({StoreIds.noAds});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
  });

  test('a later failed read keeps what the store already confirmed', () async {
    final store = FakeStore(owned: {StoreIds.noAds});
    final container = await _make(store);
    await container.read(storeEntitlementsProvider.notifier).sync();
    store.entitlementsError = Exception('down');
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
  });

  test('a refund the store reports takes the entitlement away', () async {
    final store = FakeStore(owned: {StoreIds.noAds});
    final container = await _make(store);
    await container.read(storeEntitlementsProvider.notifier).sync();
    store.owned = {};
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), isEmpty);
  });

  test('with no store key the app has no store, and says so once', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance())],
    );
    addTearDown(container.dispose);
    expect(container.read(storeAvailableProvider), isFalse);
    expect(container.read(storeEntitlementsProvider), isEmpty);
  });
}
