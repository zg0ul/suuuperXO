import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide StoreProduct;
import 'package:suuuperxo/features/store/data/entitlement_rules.dart';
import 'package:suuuperxo/features/store/data/store_config.dart';
import 'package:suuuperxo/features/store/domain/ad_revenue.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/domain/store_repository.dart';

/// RevenueCat behind [StoreRepository]. The only file that imports `purchases_flutter`.
///
/// It sells, restores and records purchases. In an App Store build it never decides what is owned: the SDK keeps its
/// answer, and whether that answer was verified, in app storage that can be edited. Ownership is Apple's signed record,
/// which iOS checks on the phone (`AppDelegate.swift`) and which needs neither RevenueCat nor our server. The Test Store
/// has no Apple record, so there RevenueCat's answer is used.
///
/// The SDK starts at every launch, right after the first ownership read. Players stay anonymous to RevenueCat: no
/// Firebase uid or any other identity is passed, so purchases follow the Apple account.
class RevenueCatStore implements StoreRepository {
  RevenueCatStore(this._config);

  static const _apple = MethodChannel('suuuperxo/purchases');

  final StoreConfig _config;
  final _changes = StreamController<Set<String>>.broadcast();
  Future<void>? _started;

  /// What RevenueCat was last checked against, so each purchase is reported at most once per launch.
  Set<String> _recorded = const {};
  Future<Set<String>> _reading = Future.value(const {});

  @override
  bool get available => true;

  Future<void> _start() async {
    try {
      await (_started ??= _configure());
    } catch (_) {
      // A failed start is retried by the next call instead of disabling the store for the session.
      _started = null;
      rethrow;
    }
  }

  Future<void> _configure() async {
    // Informational: the SDK reports whether each answer was signed by RevenueCat, so a failed one can be ignored.
    await Purchases.configure(
      PurchasesConfiguration(_config.apiKey)..entitlementVerificationMode = EntitlementVerificationMode.informational,
    );
    Purchases.addCustomerInfoUpdateListener((info) => unawaited(_publish(info)));
  }

  /// RevenueCat noticed a change (an approved Ask to Buy, a refund), so ownership is read again.
  Future<void> _publish(CustomerInfo info) async {
    try {
      if (await _ownedAfter(info) case final owned?) _changes.add(owned);
    } catch (e) {
      debugPrint('Store: could not read ownership after a change: $e');
    }
  }

  /// One read at a time, so an answer from before a purchase or refund can never arrive after a newer one.
  Future<Set<String>> _readApple() => _reading = _reading.catchError((_) => const <String>{}).then((_) => _askApple());

  Future<Set<String>> _askApple() async =>
      entitlementsForProducts(await _apple.invokeListMethod<String>('ownedProducts') ?? const []);

  /// What is owned once RevenueCat has answered with [info]. Null when nobody trustworthy could say.
  Future<Set<String>?> _ownedAfter(CustomerInfo info) async =>
      _config.isTestStore ? _entitlementsOf(info) : await _readApple();

  /// What is owned when RevenueCat failed: Apple may still have the purchase. Null when nobody could say.
  Future<Set<String>?> _ownedWithoutRevenueCat() async {
    if (_config.isTestStore) return null;
    try {
      return await _readApple();
    } catch (e) {
      debugPrint('Store: could not read the Apple purchase record: $e');
      return null;
    }
  }

  /// Null when the answer failed verification (see [trustedEntitlements]).
  static Set<String>? _entitlementsOf(CustomerInfo info) => trustedEntitlements(
    info.entitlements.active.keys.toSet(),
    verificationFailed: info.entitlements.verification == VerificationResult.failed,
  );

  @override
  Stream<Set<String>> get entitlementChanges => _changes.stream;

  @override
  Future<Set<String>> entitlements() async {
    if (!_config.isTestStore) {
      final owned = await _readApple();
      unawaited(_record(owned));
      return owned;
    }
    await _start();
    return _entitlementsOf(await Purchases.getCustomerInfo()) ?? (throw Exception('Entitlements failed verification.'));
  }

  /// Starts RevenueCat and tells it about a purchase it doesn't know. After a reinstall the player is
  /// a new anonymous customer there, so support couldn't find the purchase; reporting it merges the two customers.
  /// Never `restorePurchases`: that can open a sign-in prompt.
  Future<void> _record(Set<String> owned) async {
    try {
      await _start();
      if (_recorded.containsAll(owned)) return;
      _recorded = owned;
      final info = await Purchases.getCustomerInfo();
      if (!info.entitlements.active.keys.toSet().containsAll(owned)) await Purchases.syncPurchasesForResult();
    } catch (e) {
      _recorded = const {};
      debugPrint('Store: RevenueCat is not up to date: $e');
    }
  }

  Future<Map<String, Package>> _packages() async {
    final offerings = await Purchases.getOfferings();
    final offering = offerings.getOffering(StoreIds.offering) ?? offerings.current;
    if (offering == null) throw const StoreOffersException('No offering is configured.');
    return {for (final package in offering.availablePackages) package.identifier: package};
  }

  @override
  Future<List<StoreOffer>> offers() async {
    try {
      await _start();
      final packages = await _packages();
      return [
        for (final product in StoreProduct.values)
          if (packages[product.package] case final package?)
            StoreOffer(product: product, priceString: package.storeProduct.priceString),
      ];
    } on StoreOffersException {
      rethrow;
    } catch (e) {
      throw StoreOffersException('$e');
    }
  }

  @override
  Future<PurchaseOutcome> buy(StoreProduct product) async {
    try {
      await _start();
      final package = (await _packages())[product.package];
      if (package == null) return const PurchaseFailed('product_unavailable');
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final owned = await _ownedAfter(result.customerInfo);
      if (owned == null) return const PurchaseFailed('unverified');
      // The purchase just succeeded, so it counts now even if Apple's list is a moment behind.
      _changes.add(_config.isTestStore ? owned : {...owned, ...product.grants});
      return const PurchaseSucceeded();
    } on StoreOffersException {
      return const PurchaseFailed('product_unavailable');
    } on PlatformException catch (e) {
      return switch (PurchasesErrorHelper.getErrorCode(e)) {
        PurchasesErrorCode.purchaseCancelledError => const PurchaseCancelled(),
        PurchasesErrorCode.paymentPendingError => const PurchasePending(),
        PurchasesErrorCode.productAlreadyPurchasedError => await _alreadyPurchased(product),
        final code => await _paidAnyway(product, PurchaseFailed(code.name)),
      };
    } catch (e) {
      debugPrint('Store: purchase failed: $e');
      return const PurchaseFailed('unknown');
    }
  }

  /// Apple can take the payment and RevenueCat fail right after. Someone who paid gets what they bought.
  Future<PurchaseOutcome> _paidAnyway(StoreProduct product, PurchaseFailed failure) async {
    final owned = await _ownedWithoutRevenueCat();
    if (owned == null || !owned.contains(product.entitlement)) return failure;
    _changes.add(owned);
    return const PurchaseSucceeded();
  }

  /// The store knows the player owns it but the app did not: sync, and report what the store now says.
  Future<PurchaseOutcome> _alreadyPurchased(StoreProduct product) async {
    final owned = await _restored();
    if (owned != null) _changes.add(owned);
    return outcomeAfterAlreadyPurchased(product, owned);
  }

  /// What is owned after a restore. Null when it failed and Apple's record shows nothing either.
  Future<Set<String>?> _restored() async {
    try {
      await _start();
      return await _ownedAfter(await Purchases.restorePurchases());
    } catch (e) {
      debugPrint('Store: restore failed: $e');
      final owned = await _ownedWithoutRevenueCat();
      return owned == null || owned.isEmpty ? null : owned;
    }
  }

  @override
  Future<String?> supportId() async {
    try {
      await _start();
      return await Purchases.appUserID;
    } catch (e) {
      debugPrint('Store: no support id: $e');
      return null;
    }
  }

  @override
  Future<void> recordAdRevenue(AdRevenue revenue) async {
    try {
      await _start();
      await Purchases.adTracker.trackAdRevenue(
        AdRevenueData(
          networkName: revenue.network,
          mediatorName: AdMediatorName.adMob,
          adFormat: revenue.fullScreen ? AdFormat.interstitial : AdFormat.banner,
          placement: revenue.placement,
          adUnitId: revenue.adUnitId,
          impressionId: revenue.impressionId,
          revenueMicros: revenue.micros,
          currency: revenue.currency,
          precision: switch (revenue.accuracy) {
            AdRevenueAccuracy.exact => AdRevenuePrecision.exact,
            AdRevenueAccuracy.publisherDefined => AdRevenuePrecision.publisherDefined,
            AdRevenueAccuracy.estimated => AdRevenuePrecision.estimated,
            AdRevenueAccuracy.unknown => AdRevenuePrecision.unknown,
          },
        ),
      );
    } catch (e) {
      debugPrint('Store: ad revenue not reported: $e');
    }
  }

  @override
  Future<RestoreOutcome> restore() async {
    final owned = await _restored();
    if (owned == null) return RestoreOutcome.failed;
    _changes.add(owned);
    return owned.isEmpty ? RestoreOutcome.nothingToRestore : RestoreOutcome.restored;
  }
}
