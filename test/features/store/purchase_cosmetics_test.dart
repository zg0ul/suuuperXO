import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

import 'fake_store.dart';

const _packItem = CosmeticDefinition(
  id: 'symbol.test_pack',
  category: CosmeticCategory.symbolStyle,
  unlock: Purchase(StoreIds.supporterPack),
);

void main() {
  group('LocalEntitlements and Purchase items', () {
    test('a pack item is owned while its entitlement is held, and not before', () {
      expect(const LocalEntitlements().ownsDefinition(_packItem), isFalse);
      expect(const LocalEntitlements(storeEntitlements: {StoreIds.supporterPack}).ownsDefinition(_packItem), isTrue);
    });

    test('Remove Ads alone does not own a pack item', () {
      expect(const LocalEntitlements(storeEntitlements: {StoreIds.noAds}).ownsDefinition(_packItem), isFalse);
    });

    test('level, matches and coins never unlock a pack item', () {
      const rich = LocalEntitlements(matches: 9999, level: 99, achievements: {'a'}, purchased: {'other'});
      expect(rich.ownsDefinition(_packItem), isFalse);
    });

    test('writing a pack item into the coin purchases saved on the phone does not own it', () {
      expect(const LocalEntitlements(purchased: {'symbol.test_pack'}).ownsDefinition(_packItem), isFalse);
    });

    test('an unknown id is never owned', () {
      expect(const LocalEntitlements(storeEntitlements: {StoreIds.supporterPack}).owns('symbol.nope'), isFalse);
    });
  });

  group('entitlementsProvider', () {
    Future<ProviderContainer> make(Set<String> owned) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
          storeRepositoryProvider.overrideWithValue(FakeStore(owned: owned)),
        ],
      );
      addTearDown(container.dispose);
      await container.read(storeEntitlementsProvider.notifier).ready;
      return container;
    }

    test('is fed by what the store says the player owns', () async {
      final container = await make({StoreIds.supporterPack, StoreIds.noAds});
      final service = container.read(entitlementsProvider) as LocalEntitlements;
      expect(service.storeEntitlements, {StoreIds.supporterPack, StoreIds.noAds});
    });

    test('every pack item in the catalog is owned with the pack, and none without it', () async {
      final items = cosmeticCatalog.where((c) => c.unlock is Purchase);
      expect(items.map((i) => i.id), everyElement(isIn(supporterPackItemIds)));
      final owner = (await make({StoreIds.supporterPack})).read(entitlementsProvider);
      final stranger = (await make({})).read(entitlementsProvider);
      for (final item in items) {
        expect(owner.owns(item.id), isTrue, reason: item.id);
        expect(stranger.owns(item.id), isFalse, reason: item.id);
      }
    });
  });

  group('the Supporter Pack list', () {
    test('matches the catalog: every listed item that exists is a pack item, and every pack item is listed', () {
      for (final id in supporterPackItemIds) {
        final item = cosmeticById(id);
        // The catalog may not have an id yet; the card then shows a plain star for it.
        if (item != null) {
          expect(item.unlock, isA<Purchase>(), reason: id);
          expect((item.unlock as Purchase).entitlement, StoreIds.supporterPack, reason: id);
        }
      }
      for (final item in cosmeticCatalog.where((c) => c.unlock is Purchase)) {
        expect(supporterPackItemIds, contains(item.id));
      }
    });

    test('has the six items the card promises, once each', () {
      expect(supporterPackItemIds.toSet(), hasLength(6));
    });
  });
}
