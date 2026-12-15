import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/store/data/store_config.dart';

void main() {
  group('StoreConfig.forFlavor', () {
    test('dev and staging debug builds on iOS use the RevenueCat Test Store', () {
      for (final flavor in ['dev', 'staging']) {
        final config = StoreConfig.forFlavor(flavor, TargetPlatform.iOS, release: false);
        expect(config, isNotNull, reason: flavor);
        expect(config!.isTestStore, isTrue, reason: flavor);
      }
    });

    test('the Test Store is never reachable from a release build', () {
      for (final flavor in ['dev', 'staging', 'prod', 'other', null]) {
        for (final platform in TargetPlatform.values) {
          final config = StoreConfig.forFlavor(flavor, platform, release: true);
          expect(config?.isTestStore ?? false, isFalse, reason: '$flavor $platform');
        }
      }
    });

    test('dev and staging release builds have no store', () {
      for (final flavor in ['dev', 'staging']) {
        expect(StoreConfig.forFlavor(flavor, TargetPlatform.iOS, release: true), isNull);
      }
    });

    test('prod on iOS uses the App Store project, in debug builds too', () {
      for (final release in [true, false]) {
        final config = StoreConfig.forFlavor('prod', TargetPlatform.iOS, release: release);
        expect(config, isNotNull);
        expect(config!.isTestStore, isFalse);
      }
    });

    test('Android, other platforms and unknown flavors have no store', () {
      for (final release in [true, false]) {
        for (final flavor in ['dev', 'staging', 'prod']) {
          expect(StoreConfig.forFlavor(flavor, TargetPlatform.android, release: release), isNull);
          expect(StoreConfig.forFlavor(flavor, TargetPlatform.macOS, release: release), isNull);
        }
        expect(StoreConfig.forFlavor('whatever', TargetPlatform.iOS, release: release), isNull);
        expect(StoreConfig.forFlavor(null, TargetPlatform.iOS, release: release), isNull);
      }
    });

    test('the two projects never share a key', () {
      final test = StoreConfig.forFlavor('dev', TargetPlatform.iOS, release: false)!;
      final prod = StoreConfig.forFlavor('prod', TargetPlatform.iOS, release: true)!;
      // Both are empty until RevenueCat is set up; once filled they must differ.
      if (test.hasKey && prod.hasKey) expect(test.apiKey, isNot(prod.apiKey));
    });

    test(
      'dev debug builds have the Test Store key',
      () => expect(StoreConfig.forFlavor('dev', TargetPlatform.iOS, release: false)!.apiKey, startsWith('test_')),
    );

    test(
      'prod iOS has a RevenueCat key',
      () => expect(StoreConfig.forFlavor('prod', TargetPlatform.iOS, release: true)!.apiKey, startsWith('appl_')),
      skip: 'filled in when RevenueCat is set up',
    );

    test('a Test Store key is recognisable, so it is never pasted into the prod slot', () {
      final prod = StoreConfig.forFlavor('prod', TargetPlatform.iOS, release: true)!;
      if (prod.hasKey) expect(prod.apiKey, isNot(startsWith('test_')));
    });
  });
}
