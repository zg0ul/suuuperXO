import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';

import 'fake_store.dart';

Future<({ProviderContainer container, SharedPreferences prefs})> _make(
  FakeStore store, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      storeRepositoryProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, prefs: preferences);
}

void main() {
  const cacheKey = StoreEntitlementsNotifier.cacheKey;

  test('starts from the copy on the phone, before the store has answered', () async {
    final (:container, prefs: _) = await _make(
      FakeStore(),
      prefs: {
        cacheKey: [StoreIds.noAds],
      },
    );
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
  });

  test('owns nothing on a fresh install, and survives unreadable storage', () async {
    final (:container, prefs: _) = await _make(FakeStore());
    expect(container.read(storeEntitlementsProvider), isEmpty);

    final broken = ProviderContainer(overrides: [storeRepositoryProvider.overrideWithValue(FakeStore())]);
    addTearDown(broken.dispose);
    expect(broken.read(storeEntitlementsProvider), isEmpty, reason: 'no SharedPreferences at all must not throw');
  });

  test('sync takes the store answer and rewrites the copy', () async {
    final store = FakeStore(owned: {StoreIds.noAds, StoreIds.supporterPack});
    final (:container, :prefs) = await _make(store);
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds, StoreIds.supporterPack});
    expect(prefs.getStringList(cacheKey), unorderedEquals([StoreIds.noAds, StoreIds.supporterPack]));
  });

  test('changes pushed by the store (a purchase, an approved Ask to Buy) update state and the copy', () async {
    final store = FakeStore();
    final (:container, :prefs) = await _make(store);
    container.listen(storeEntitlementsProvider, (_, _) {});
    store.push({StoreIds.noAds});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
    expect(prefs.getStringList(cacheKey), [StoreIds.noAds]);
  });

  test('a store that cannot be reached keeps what the player already paid for', () async {
    final store = FakeStore()..entitlementsError = Exception('offline');
    final (:container, prefs: _) = await _make(
      store,
      prefs: {
        cacheKey: [StoreIds.noAds],
      },
    );
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
  });

  test('a store the build does not have never clears the copy', () async {
    final store = FakeStore(available: false);
    final (:container, prefs: _) = await _make(
      store,
      prefs: {
        cacheKey: [StoreIds.noAds],
      },
    );
    await container.read(storeEntitlementsProvider.notifier).sync();
    expect(container.read(storeEntitlementsProvider), {StoreIds.noAds});
  });

  test('a refund the store reports takes the entitlement away', () async {
    final store = FakeStore();
    final (:container, prefs: _) = await _make(
      store,
      prefs: {
        cacheKey: [StoreIds.noAds],
      },
    );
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
