import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/store/data/revenuecat_store.dart';
import 'package:suuuperxo/features/store/data/store_config.dart';
import 'package:suuuperxo/features/store/domain/ad_revenue.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';

const _revenueCat = MethodChannel('purchases_flutter');
const _apple = MethodChannel('suuuperxo/purchases');
const _date = '2026-12-21T00:00:00Z';

const _appStore = StoreConfig(apiKey: 'appl_x', isTestStore: false);
const _testStore = StoreConfig(apiKey: 'test_x', isTestStore: true);

/// RevenueCat's answer, marked verified. Its copy on the phone can be edited to say exactly this.
Map<String, Object?> _customerInfo(Set<String> active) {
  final entitlements = {
    for (final id in active)
      id: {
        'identifier': id,
        'isActive': true,
        'willRenew': false,
        'latestPurchaseDate': _date,
        'originalPurchaseDate': _date,
        'productIdentifier': 'p',
        'isSandbox': false,
        'verification': 'VERIFIED',
      },
  };
  return {
    'entitlements': {'all': entitlements, 'active': entitlements, 'verification': 'VERIFIED'},
    'allPurchaseDates': <String, Object?>{},
    'activeSubscriptions': <String>[],
    'allPurchasedProductIdentifiers': <String>[],
    'nonSubscriptionTransactions': <Object>[],
    'firstSeen': _date,
    'originalAppUserId': 'anonymous',
    'allExpirationDates': <String, Object?>{},
    'requestDate': _date,
  };
}

final _offerings = {
  'all': {
    StoreIds.offering: {
      'identifier': StoreIds.offering,
      'serverDescription': '',
      'metadata': <String, Object>{},
      'availablePackages': [
        for (final product in StoreProduct.values)
          {
            'identifier': product.package,
            'packageType': 'CUSTOM',
            'product': {
              'identifier': product.productId,
              'description': '',
              'title': '',
              'price': 1.0,
              'priceString': r'$1',
              'currencyCode': 'USD',
            },
            'presentedOfferingContext': {'offeringIdentifier': StoreIds.offering},
          },
      ],
    },
  },
};

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late List<String> calls;
  Object? adReport;
  late List<String> appleOwns;
  late Set<String> revenueCatSays;
  late Map<String, Exception> failures;
  Completer<void>? holdAppleRead;
  void Function()? onPurchase;

  setUp(() {
    calls = [];
    adReport = null;
    appleOwns = [];
    revenueCatSays = {};
    failures = {};
    onPurchase = null;
    holdAppleRead = null;
    messenger.setMockMethodCallHandler(_apple, (call) async {
      calls.add(call.method);
      final answer = [...appleOwns];
      await holdAppleRead?.future;
      return answer;
    });
    messenger.setMockMethodCallHandler(_revenueCat, (call) async {
      calls.add(call.method);
      if (call.method == 'purchasePackage') onPurchase?.call();
      if (call.method == 'trackAdRevenue') adReport = call.arguments;
      if (failures[call.method] case final error?) throw error;
      return switch (call.method) {
        'getOfferings' => _offerings,
        'getAppUserID' => 'anonymous',
        'getCustomerInfo' || 'restorePurchases' || 'syncPurchasesForResult' => _customerInfo(revenueCatSays),
        'purchasePackage' => {
          'customerInfo': _customerInfo(revenueCatSays),
          'transaction': {'transactionIdentifier': 't', 'productIdentifier': 'p', 'purchaseDate': _date},
        },
        _ => null,
      };
    });
  });
  tearDown(() {
    messenger
      ..setMockMethodCallHandler(_apple, null)
      ..setMockMethodCallHandler(_revenueCat, null);
  });

  /// RevenueCat reporting a change by itself.
  Future<void> revenueCatChanges() => messenger.handlePlatformMessage(
    _revenueCat.name,
    const StandardMethodCodec().encodeMethodCall(
      MethodCall('Purchases-CustomerInfoUpdated', _customerInfo(revenueCatSays)),
    ),
    (_) {},
  );

  group('App Store build: only the signed Apple record grants', () {
    test('a RevenueCat answer claiming everything unlocks nothing on its own', () async {
      revenueCatSays = {StoreIds.noAds, StoreIds.supporterPack};
      final store = RevenueCatStore(_appStore);
      expect(await store.entitlements(), isEmpty);
      expect(await store.restore(), RestoreOutcome.nothingToRestore);

      final changes = <Set<String>>[];
      final subscription = store.entitlementChanges.listen(changes.add);
      await revenueCatChanges();
      await pumpEventQueue();
      expect(changes, isNotEmpty);
      expect(changes, everyElement(isEmpty));
      await subscription.cancel();
    });

    test('Remove Ads grants no_ads, the Supporter Pack grants both, an unknown product nothing', () async {
      final store = RevenueCatStore(_appStore);
      appleOwns = [StoreIds.removeAdsProduct];
      expect(await store.entitlements(), {StoreIds.noAds});
      appleOwns = [StoreIds.supporterPackProduct];
      expect(await store.entitlements(), {StoreIds.noAds, StoreIds.supporterPack});
      appleOwns = ['com.example.other'];
      expect(await store.entitlements(), isEmpty);
    });

    test('ownership is read when RevenueCat cannot start at all', () async {
      appleOwns = [StoreIds.removeAdsProduct];
      failures['setupPurchases'] = PlatformException(code: '10');
      expect(await RevenueCatStore(_appStore).entitlements(), {StoreIds.noAds});
      await pumpEventQueue();
    });

    test('RevenueCat still starts at launch, to report purchases and hear about approvals', () async {
      await RevenueCatStore(_appStore).entitlements();
      await pumpEventQueue();
      expect(calls.take(2), ['ownedProducts', 'setupPurchases']);
    });

    group('after a reinstall RevenueCat has a new customer with no purchases', () {
      int syncs() => calls.where((call) => call == 'syncPurchasesForResult').length;

      test('a purchase it does not know is reported once, without the restore that can ask for a sign-in', () async {
        appleOwns = [StoreIds.removeAdsProduct];
        final store = RevenueCatStore(_appStore);
        await Future.wait([store.entitlements(), store.entitlements()]);
        await pumpEventQueue();
        await store.entitlements();
        await pumpEventQueue();
        expect(syncs(), 1);
        expect(calls, isNot(contains('restorePurchases')));
      });

      test('nothing is reported when it already knows, or when nothing is owned', () async {
        await RevenueCatStore(_appStore).entitlements();
        await pumpEventQueue();
        appleOwns = [StoreIds.supporterPackProduct];
        revenueCatSays = {StoreIds.noAds, StoreIds.supporterPack};
        await RevenueCatStore(_appStore).entitlements();
        await pumpEventQueue();
        expect(syncs(), 0);
      });

      test('something bought elsewhere later in the same session is reported too', () async {
        appleOwns = [StoreIds.removeAdsProduct];
        revenueCatSays = {StoreIds.noAds};
        final store = RevenueCatStore(_appStore);
        await store.entitlements();
        await pumpEventQueue();
        expect(syncs(), 0);
        appleOwns = [StoreIds.removeAdsProduct, StoreIds.supporterPackProduct];
        await store.entitlements();
        await pumpEventQueue();
        expect(syncs(), 1);
      });

      test('a failed report keeps the purchase unlocked and is tried again at the next check', () async {
        appleOwns = [StoreIds.removeAdsProduct];
        failures['syncPurchasesForResult'] = PlatformException(code: '10');
        final store = RevenueCatStore(_appStore);
        expect(await store.entitlements(), {StoreIds.noAds});
        await pumpEventQueue();
        failures.clear();
        expect(await store.entitlements(), {StoreIds.noAds});
        await pumpEventQueue();
        expect(syncs(), 2);
      });
    });

    test('a change makes the app read Apple again: a refund locks', () async {
      appleOwns = [StoreIds.removeAdsProduct];
      revenueCatSays = {StoreIds.noAds};
      final store = RevenueCatStore(_appStore);
      await store.entitlements();
      await pumpEventQueue();
      appleOwns = [];
      final next = store.entitlementChanges.first;
      await revenueCatChanges();
      expect(await next, isEmpty);
    });

    test('a purchase unlocks at once, even if the Apple list has not caught up', () async {
      final store = RevenueCatStore(_appStore);
      Set<String>? owned;
      final subscription = store.entitlementChanges.listen((next) => owned = next);
      expect(await store.buy(StoreProduct.supporterPack), isA<PurchaseSucceeded>());
      await pumpEventQueue();
      expect(owned, {StoreIds.noAds, StoreIds.supporterPack});
      await subscription.cancel();
    });

    test('paid, but RevenueCat could not be reached: the player still gets it', () async {
      onPurchase = () => appleOwns = [StoreIds.removeAdsProduct];
      failures['purchasePackage'] = PlatformException(code: '10');
      final store = RevenueCatStore(_appStore);
      Set<String>? owned;
      final subscription = store.entitlementChanges.listen((next) => owned = next);
      expect(await store.buy(StoreProduct.removeAds), isA<PurchaseSucceeded>());
      await pumpEventQueue();
      expect(owned, {StoreIds.noAds});
      await subscription.cancel();
    });

    test('a slow read that began before the purchase cannot lock it again', () async {
      final store = RevenueCatStore(_appStore);
      await store.entitlements();
      await pumpEventQueue();
      Set<String>? owned;
      final subscription = store.entitlementChanges.listen((next) => owned = next);
      final slow = holdAppleRead = Completer<void>();
      await revenueCatChanges();
      await pumpEventQueue();
      holdAppleRead = null;
      appleOwns = [StoreIds.removeAdsProduct];
      final purchase = store.buy(StoreProduct.removeAds);
      await pumpEventQueue();
      slow.complete();
      await purchase;
      await pumpEventQueue();
      expect(owned, {StoreIds.noAds});
      await subscription.cancel();
    });

    test('a purchase that failed grants nothing', () async {
      failures['purchasePackage'] = PlatformException(code: '10');
      expect(await RevenueCatStore(_appStore).buy(StoreProduct.removeAds), isA<PurchaseFailed>());
    });

    test('restore works from the Apple record when RevenueCat is down, and fails when there is none', () async {
      failures['restorePurchases'] = PlatformException(code: '10');
      final store = RevenueCatStore(_appStore);
      expect(await store.restore(), RestoreOutcome.failed);
      appleOwns = [StoreIds.removeAdsProduct];
      expect(await store.restore(), RestoreOutcome.restored);
    });
  });

  test('the support id is the RevenueCat customer id, and null when the SDK cannot start', () async {
    expect(await RevenueCatStore(_appStore).supportId(), 'anonymous');
    failures['setupPurchases'] = PlatformException(code: '10');
    expect(await RevenueCatStore(_appStore).supportId(), isNull);
  });

  group('ad revenue', () {
    const revenue = AdRevenue(
      fullScreen: true,
      placement: 'match_break',
      adUnitId: 'unit',
      impressionId: 'view-1',
      network: 'AdMob',
      micros: 1234,
      currency: 'USD',
      accuracy: AdRevenueAccuracy.estimated,
    );

    // The SDK may also announce a customer, which makes the app read Apple's record in between.
    Iterable<String> sdkCalls() => calls.where((call) => call != 'ownedProducts');

    test('reaches RevenueCat with everything it needs to add it up', () async {
      await RevenueCatStore(_appStore).recordAdRevenue(revenue);
      expect(sdkCalls(), ['setupPurchases', 'trackAdRevenue']);
      expect(
        adReport,
        allOf([
          containsPair('networkName', 'AdMob'),
          containsPair('mediatorName', 'AdMob'),
          containsPair('adFormat', 'interstitial'),
          containsPair('placement', 'match_break'),
          containsPair('adUnitId', 'unit'),
          containsPair('impressionId', 'view-1'),
          containsPair('revenueMicros', 1234),
          containsPair('currency', 'USD'),
          containsPair('precision', 'estimated'),
        ]),
      );
    });

    test('a report that fails is dropped quietly', () async {
      failures['trackAdRevenue'] = PlatformException(code: '10');
      await RevenueCatStore(_appStore).recordAdRevenue(revenue);
      failures['setupPurchases'] = PlatformException(code: '10');
      await RevenueCatStore(_appStore).recordAdRevenue(revenue);
      expect(sdkCalls(), ['setupPurchases', 'trackAdRevenue', 'setupPurchases']);
    });
  });

  test('Test Store build: RevenueCat is the only record there is, and Apple is never asked', () async {
    revenueCatSays = {StoreIds.noAds};
    appleOwns = [StoreIds.supporterPackProduct];
    expect(await RevenueCatStore(_testStore).entitlements(), {StoreIds.noAds});
    expect(calls, isNot(contains('ownedProducts')));
  });
}
