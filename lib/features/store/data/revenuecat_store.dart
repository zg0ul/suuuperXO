import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide StoreProduct;
import 'package:suuuperxo/features/store/data/store_config.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/domain/store_repository.dart';

/// RevenueCat behind [StoreRepository]. The only file that imports `purchases_flutter`.
///
/// The SDK starts on first use, never at launch. Players stay anonymous to RevenueCat: no Firebase uid or any other
/// identity is passed, so purchases follow the Apple or Google account through Restore.
class RevenueCatStore implements StoreRepository {
  RevenueCatStore(this._config);

  final StoreConfig _config;
  final _changes = StreamController<Set<String>>.broadcast();
  Future<void>? _started;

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
    await Purchases.configure(PurchasesConfiguration(_config.apiKey));
    Purchases.addCustomerInfoUpdateListener((info) => _changes.add(_entitlementsOf(info)));
  }

  static Set<String> _entitlementsOf(CustomerInfo info) => info.entitlements.active.keys.toSet();

  @override
  Stream<Set<String>> get entitlementChanges => _changes.stream;

  @override
  Future<Set<String>> entitlements() async {
    await _start();
    return _entitlementsOf(await Purchases.getCustomerInfo());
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
      _changes.add(_entitlementsOf(result.customerInfo));
      return const PurchaseSucceeded();
    } on StoreOffersException {
      return const PurchaseFailed('product_unavailable');
    } on PlatformException catch (e) {
      return switch (PurchasesErrorHelper.getErrorCode(e)) {
        PurchasesErrorCode.purchaseCancelledError => const PurchaseCancelled(),
        PurchasesErrorCode.paymentPendingError => const PurchasePending(),
        final code => PurchaseFailed(code.name),
      };
    } catch (e) {
      debugPrint('Store: purchase failed: $e');
      return const PurchaseFailed('unknown');
    }
  }

  @override
  Future<RestoreOutcome> restore() async {
    try {
      await _start();
      final owned = _entitlementsOf(await Purchases.restorePurchases());
      _changes.add(owned);
      return owned.isEmpty ? RestoreOutcome.nothingToRestore : RestoreOutcome.restored;
    } catch (e) {
      debugPrint('Store: restore failed: $e');
      return RestoreOutcome.failed;
    }
  }
}
