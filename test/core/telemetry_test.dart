import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/telemetry/crash_reporting.dart';
import 'package:suuuperxo/firebase_options.dart';

void main() {
  group('crashCollectionEnabled', () {
    test('release dev/staging collect; debug needs force', () {
      for (final f in ['dev', 'staging']) {
        expect(crashCollectionEnabled(flavor: f, isDebug: false), isTrue);
        expect(crashCollectionEnabled(flavor: f, isDebug: true), isFalse);
        expect(crashCollectionEnabled(flavor: f, isDebug: true, force: true), isTrue);
      }
    });

    test('prod and unknown never collect, even forced', () {
      for (final f in ['prod', null, 'other']) {
        for (final debug in [true, false]) {
          expect(crashCollectionEnabled(flavor: f, isDebug: debug, force: true), isFalse);
        }
      }
    });
  });

  test('analytics is a no-op for prod/unknown flavors and in tests', () {
    expect(analyticsForFlavor('prod'), isA<NoopAnalytics>());
    expect(analyticsForFlavor(null), isA<NoopAnalytics>());
    expect(analyticsForFlavor('dev'), isA<FirebaseAppAnalytics>());
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final analytics = container.read(appAnalyticsProvider);
    expect(analytics, isA<NoopAnalytics>());
    analytics.matchStart(mode: 'classic', opponent: AnalyticsOpponent.bot, difficulty: 'hard');
  });

  test('flavors map to distinct Firebase apps in the same project', () {
    expect(DefaultFirebaseOptions.forFlavor('dev').appId, isNot(DefaultFirebaseOptions.forFlavor('staging').appId));
    expect(DefaultFirebaseOptions.forFlavor('dev').projectId, 'suuuperxo-dev');
    expect(() => DefaultFirebaseOptions.forFlavor('prod'), throwsStateError);
  });
}
