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

/// A match's end from the player's side. A same-device game has no single player, so it names the winning mark.
enum AnalyticsOutcome {
  win('win'),
  loss('loss'),
  draw('draw'),
  xWon('x_won'),
  oWon('o_won');

  const AnalyticsOutcome(this.wire);
  final String wire;
}

enum AnalyticsEndReason {
  boardWin('board_win'),
  draw('draw'),
  timeout('timeout'),
  resign('resign');

  const AnalyticsEndReason(this.wire);
  final String wire;
}

/// The `mode` of a coached practice game; real matches send their `GameMode` name.
const analyticsPracticeMode = 'practice';

/// Core funnel events. Fire-and-forget: never throws, never blocks gameplay.
///
/// `mode` is classic, speed or practice. The full list is in docs/environments.md.
abstract interface class AppAnalytics {
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty});
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
  });
  void adShown();
  void themeApplied(String theme);
  void onboardingComplete();

  /// The coached practice game reached its "You've got it!" panel.
  void practiceComplete();
  void roomCreated({required String mode});
  void roomJoined();
  void inviteShared();
}

/// Used in unknown flavors and tests.
class NoopAnalytics implements AppAnalytics {
  const NoopAnalytics();
  @override
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty}) {}
  @override
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
  }) {}
  @override
  void adShown() {}
  @override
  void themeApplied(String theme) {}
  @override
  void onboardingComplete() {}
  @override
  void practiceComplete() {}
  @override
  void roomCreated({required String mode}) {}
  @override
  void roomJoined() {}
  @override
  void inviteShared() {}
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
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
  }) => _log('match_end', {
    'mode': mode,
    'opponent': opponent.wire,
    'outcome': outcome.wire,
    'moves': moves,
    'reason': reason?.wire,
  });

  @override
  void adShown() => _log('ad_shown', {});

  @override
  void themeApplied(String theme) => _log('theme_applied', {'theme': theme});

  @override
  void onboardingComplete() => _log('onboarding_complete', {});

  @override
  void practiceComplete() => _log('practice_complete', {});

  @override
  void roomCreated({required String mode}) => _log('room_created', {'mode': mode});

  @override
  void roomJoined() => _log('room_joined', {});

  @override
  void inviteShared() => _log('invite_shared', {});
}

AppAnalytics analyticsForFlavor(String? flavor) =>
    telemetryFlavor(flavor) ? const FirebaseAppAnalytics() : const NoopAnalytics();

/// No-op unless built with a known flavor, so tests never touch Firebase.
final appAnalyticsProvider = Provider<AppAnalytics>((ref) => analyticsForFlavor(appFlavor));
