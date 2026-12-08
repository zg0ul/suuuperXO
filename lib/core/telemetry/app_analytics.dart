import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/crash_reporting.dart';

enum AnalyticsOpponent {
  sameDevice('same_device'),
  bot('bot'),
  online('online');

  const AnalyticsOpponent(this.wire);
  final String wire;
}

/// Core funnel events. Fire-and-forget: never throws, never blocks gameplay.
abstract interface class AppAnalytics {
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty});
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required String outcome,
    required int moves,
    String? reason,
  });
  void adShown();
  void themeApplied(String theme);
  void onboardingComplete();
}

/// Used in prod, unknown flavors and tests.
class NoopAnalytics implements AppAnalytics {
  const NoopAnalytics();
  @override
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty}) {}
  @override
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required String outcome,
    required int moves,
    String? reason,
  }) {}
  @override
  void adShown() {}
  @override
  void themeApplied(String theme) {}
  @override
  void onboardingComplete() {}
}

class FirebaseAppAnalytics implements AppAnalytics {
  const FirebaseAppAnalytics();

  void _log(String name, Map<String, Object?> params) {
    // Startup init is async: events fired before Firebase is ready are dropped.
    if (Firebase.apps.isEmpty) return;
    final clean = <String, Object>{
      for (final e in params.entries)
        if (e.value != null) e.key: e.value!,
    };
    unawaited(
      FirebaseAnalytics.instance.logEvent(name: name, parameters: clean).catchError((Object e) {
        debugPrint('Analytics "$name" failed: $e');
      }),
    );
  }

  @override
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty}) =>
      _log('match_start', {'mode': mode, 'opponent': opponent.wire, 'difficulty': difficulty});

  @override
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required String outcome,
    required int moves,
    String? reason,
  }) => _log('match_end', {
    'mode': mode,
    'opponent': opponent.wire,
    'outcome': outcome,
    'moves': moves,
    'reason': reason,
  });

  @override
  void adShown() => _log('ad_shown', {});

  @override
  void themeApplied(String theme) => _log('theme_applied', {'theme': theme});

  @override
  void onboardingComplete() => _log('onboarding_complete', {});
}

AppAnalytics analyticsForFlavor(String? flavor) =>
    telemetryFlavor(flavor) ? const FirebaseAppAnalytics() : const NoopAnalytics();

/// No-op unless built with a dev/staging flavor, so tests never touch Firebase.
final appAnalyticsProvider = Provider<AppAnalytics>((ref) => analyticsForFlavor(appFlavor));
