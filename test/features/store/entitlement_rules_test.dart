import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/store/data/entitlement_rules.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

void main() {
  group('trustedEntitlements', () {
    const active = {StoreIds.noAds};

    test('a verified or unchecked answer is taken as it is', () {
      expect(trustedEntitlements(active, verificationFailed: false), active);
      expect(trustedEntitlements(const {}, verificationFailed: false), isEmpty, reason: 'a refund still counts');
    });

    test('an answer that failed verification grants nothing and is not kept', () {
      expect(trustedEntitlements(active, verificationFailed: true), isNull);
      expect(trustedEntitlements(const {}, verificationFailed: true), isNull);
    });
  });

  group('outcomeAfterAlreadyPurchased', () {
    test('owning the entitlement after a sync means the purchase is in place', () {
      expect(outcomeAfterAlreadyPurchased(StoreProduct.removeAds, {StoreIds.noAds}), isA<PurchaseSucceeded>());
      expect(
        outcomeAfterAlreadyPurchased(StoreProduct.supporterPack, {StoreIds.noAds, StoreIds.supporterPack}),
        isA<PurchaseSucceeded>(),
      );
    });

    test('an entitlement for another product does not count', () {
      final outcome = outcomeAfterAlreadyPurchased(StoreProduct.supporterPack, {StoreIds.noAds});
      expect(outcome, isA<PurchaseFailed>());
      expect((outcome as PurchaseFailed).reason, 'productAlreadyPurchasedError');
    });

    test('a sync that gave no trusted answer is a failure', () {
      expect(outcomeAfterAlreadyPurchased(StoreProduct.removeAds, null), isA<PurchaseFailed>());
      expect(outcomeAfterAlreadyPurchased(StoreProduct.removeAds, const {}), isA<PurchaseFailed>());
    });
  });
}
