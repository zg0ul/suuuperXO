import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/telemetry/crash_reporting.dart';
import 'package:suuuperxo/firebase_options.dart';

void main() {
  group('crashCollectionEnabled', () {
    test('known flavors collect in release; debug needs force', () {
      for (final f in ['dev', 'staging', 'prod']) {
        expect(crashCollectionEnabled(flavor: f, isDebug: false), isTrue);
        expect(crashCollectionEnabled(flavor: f, isDebug: true), isFalse);
        expect(crashCollectionEnabled(flavor: f, isDebug: true, force: true), isTrue);
      }
    });

    test('unknown flavors never collect, even forced', () {
      for (final f in [null, 'other']) {
        for (final debug in [true, false]) {
          expect(crashCollectionEnabled(flavor: f, isDebug: debug, force: true), isFalse);
        }
      }
    });
  });

  test('analytics uses Firebase for known flavors and no-ops for unknown flavors and tests', () {
    for (final flavor in ['dev', 'staging', 'prod']) {
      expect(analyticsForFlavor(flavor), isA<FirebaseAppAnalytics>());
    }
    expect(analyticsForFlavor(null), isA<NoopAnalytics>());
    expect(analyticsForFlavor('other'), isA<NoopAnalytics>());
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final analytics = container.read(appAnalyticsProvider);
    expect(analytics, isA<NoopAnalytics>());
    analytics.matchStart(
      const AnalyticsMatch(
        variant: 'classic',
        timeControl: 'untimed',
        opponent: AnalyticsOpponent.bot,
        matchType: 'casual',
        difficulty: 'hard',
      ),
    );
  });

  test('Firebase options reject unsupported native platforms', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [
      TargetPlatform.fuchsia,
      TargetPlatform.linux,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      for (final flavor in ['dev', 'staging', 'prod']) {
        expect(() => DefaultFirebaseOptions.forFlavor(flavor), throwsUnsupportedError, reason: '$flavor on $platform');
      }
    }
  });

  test('each flavor selects its registered Firebase app for each platform', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, appIds) in [
      (
        TargetPlatform.android,
        [
          '1:9303332921:android:c8099ebddf33b20d0395e8',
          '1:9303332921:android:bd7ca6b8cc8728200395e8',
          '1:211187181566:android:f49005ab97deef5ce7c2af',
        ],
      ),
      (
        TargetPlatform.iOS,
        [
          '1:9303332921:ios:d1026afe912e5bc90395e8',
          '1:9303332921:ios:c484096fa6d6cd610395e8',
          '1:211187181566:ios:5153b5ef4224ba4fe7c2af',
        ],
      ),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      for (final (index, flavor) in ['dev', 'staging', 'prod'].indexed) {
        final options = DefaultFirebaseOptions.forFlavor(flavor);
        expect(options.appId, appIds[index]);
        expect(options.projectId, index == 2 ? 'suuuperxo' : 'suuuperxo-dev');
      }
      expect(() => DefaultFirebaseOptions.forFlavor(null), throwsStateError);
      expect(() => DefaultFirebaseOptions.forFlavor('other'), throwsStateError);
    }
  });
}
