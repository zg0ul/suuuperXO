import 'package:flutter/foundation.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

/// What the products in Apple's signed record unlock. A product this app doesn't know grants nothing.
Set<String> entitlementsForProducts(Iterable<String> productIds) => {
  for (final product in StoreProduct.values)
    if (productIds.contains(product.productId)) ...product.grants,
};

/// What a RevenueCat answer may grant in a Test Store build, kept free of the SDK so it can be tested without it.
///
/// Null when the answer failed RevenueCat's own verification (a forged or tampered response): it grants nothing new
/// and must not replace what the store already confirmed. Not requested and verified answers are taken as they are.
Set<String>? trustedEntitlements(Set<String> active, {required bool verificationFailed}) {
  if (!verificationFailed) return active;
  debugPrint('Store: entitlements failed verification; ignoring them.');
  return null;
}

/// The store says the player already owns the product, so the app is out of step with it. After a sync, owning the
/// entitlement means the purchase is in place; anything else, including an answer nobody could trust, is a failure.
PurchaseOutcome outcomeAfterAlreadyPurchased(StoreProduct product, Set<String>? owned) =>
    owned != null && owned.contains(product.entitlement)
    ? const PurchaseSucceeded()
    : const PurchaseFailed('productAlreadyPurchasedError');
