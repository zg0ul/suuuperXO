import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/store/data/store_config.dart';

void main() {
  group('StoreConfig.forFlavor', () {
    test('dev and staging debug builds on iOS use the RevenueCat Test Store', () {
      for (final flavor in ['dev', 'staging']) {
        final config = StoreConfig.forFlavor(flavor, TargetPlatform.iOS, debug: true);
        expect(config, isNotNull, reason: flavor);
        expect(config!.isTestStore, isTrue, reason: flavor);
      }
    });

    test('the Test Store is reachable only from debug builds, never profile or release', () {
      for (final flavor in ['dev', 'staging', 'prod', 'other', null]) {
        for (final platform in TargetPlatform.values) {
          final config = StoreConfig.forFlavor(flavor, platform, debug: false);
          expect(config?.isTestStore ?? false, isFalse, reason: '$flavor $platform');
        }
      }
    });

    test('dev and staging profile and release builds have no store', () {
      for (final flavor in ['dev', 'staging']) {
        expect(StoreConfig.forFlavor(flavor, TargetPlatform.iOS, debug: false), isNull);
      }
    });

    test('prod on iOS uses the App Store project, in debug builds too', () {
      for (final debug in [true, false]) {
        final config = StoreConfig.forFlavor('prod', TargetPlatform.iOS, debug: debug);
        expect(config, isNotNull);
        expect(config!.isTestStore, isFalse);
      }
    });

    test('Android, other platforms and unknown flavors have no store', () {
      for (final debug in [true, false]) {
        for (final flavor in ['dev', 'staging', 'prod']) {
          expect(StoreConfig.forFlavor(flavor, TargetPlatform.android, debug: debug), isNull);
          expect(StoreConfig.forFlavor(flavor, TargetPlatform.macOS, debug: debug), isNull);
        }
        expect(StoreConfig.forFlavor('whatever', TargetPlatform.iOS, debug: debug), isNull);
        expect(StoreConfig.forFlavor(null, TargetPlatform.iOS, debug: debug), isNull);
      }
    });

    test('the two projects never share a key', () {
      final test = StoreConfig.forFlavor('dev', TargetPlatform.iOS, debug: true)!;
      final prod = StoreConfig.forFlavor('prod', TargetPlatform.iOS, debug: false)!;
      // Both are empty until RevenueCat is set up; once filled they must differ.
      if (test.hasKey && prod.hasKey) expect(test.apiKey, isNot(prod.apiKey));
    });

    test('a profile build is not a debug build, so it never gets the Test Store', () {
      // RevenueCat aborts any natively optimised (Release or Profile) iOS build that uses a Test Store key.
      for (final flavor in ['dev', 'staging']) {
        expect(StoreConfig.forFlavor(flavor, TargetPlatform.iOS, debug: false)?.isTestStore ?? false, isFalse);
      }
    });

    test(
      'dev debug builds have the Test Store key',
      () => expect(StoreConfig.forFlavor('dev', TargetPlatform.iOS, debug: true)!.apiKey, startsWith('test_')),
    );

    test(
      'prod iOS has a RevenueCat key',
      () => expect(StoreConfig.forFlavor('prod', TargetPlatform.iOS, debug: false)!.apiKey, startsWith('appl_')),
      skip: 'filled in when RevenueCat is set up',
    );

    test('a Test Store key is recognisable, so it is never pasted into the prod slot', () {
      final prod = StoreConfig.forFlavor('prod', TargetPlatform.iOS, debug: false)!;
      if (prod.hasKey) expect(prod.apiKey, isNot(startsWith('test_')));
    });
  });
}
