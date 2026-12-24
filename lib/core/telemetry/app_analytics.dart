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
  /// Three boards in a line.
  boardWin('board_win'),

  /// Reset Rush: five captured boards.
  majority('majority'),

  /// No open board left; more captured boards won.
  mostBoards('most_boards'),
  draw('draw'),
  timeout('timeout'),
  resign('resign');

  const AnalyticsEndReason(this.wire);
  final String wire;
}

/// What every match event says about the match. Plain strings: `core` knows nothing about the game feature, which
/// passes its stable wire ids (`GameVariant.wire`, `TimeControl.wire`).
class AnalyticsMatch {
  const AnalyticsMatch({
    required this.variant,
    required this.timeControl,
    required this.opponent,
    required this.matchType,
    this.difficulty,
  });

  /// `classic`, `reset_rush`.
  final String variant;

  /// `untimed`, `turn_15`, `turn_30`, `turn_60`.
  final String timeControl;
  final AnalyticsOpponent opponent;

  /// `casual`, `private`, `practice`.
  final String matchType;

  /// The bot's level; null for other opponents.
  final String? difficulty;

  Map<String, Object?> get params => {
    'variant': variant,
    'time_control': timeControl,
    'opponent': opponent.wire,
    'match_type': matchType,
    'difficulty': difficulty,
  };
}

/// Product events. Fire-and-forget: never throws, never blocks gameplay. Nothing here identifies a player or
/// carries a board: counts and stable ids only. The full list is in docs/analytics.md.
abstract interface class AppAnalytics {
  /// [rematch]: a new match in the same session with the same opponent (Play again, or a room's rematch).
  void matchStart(AnalyticsMatch match, {bool rematch = false});
  void matchEnd(
    AnalyticsMatch match, {
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
    int? durationSeconds,
    int? resets,
    int? boardsWon,
    int? boardsLost,
  });

  /// A local match left unfinished from its menu (Quit or Restart). Online matches cannot be abandoned: they end
  /// by resign, timeout or expiry.
  void matchAbandon(AnalyticsMatch match, {required int moves});

  /// An online player answered the rematch question.
  void rematchVote(AnalyticsMatch match, {required bool accept});
  void adShown();

  /// A cosmetic was equipped from the Locker.
  void cosmeticEquipped({required String category, required String item});

  /// A cosmetic became owned. [source] is how: `level`, `achievement`, `matches`, `coins`.
  void cosmeticUnlocked({required String item, required String source});
  void onboardingComplete();

  /// The coached practice game reached its "You've got it!" panel.
  void practiceComplete();
  void roomCreated({required String variant, required String timeControl});
  void roomJoined();
  void inviteShared();
  void puzzleStart({required int winIn, required bool today});
  void puzzleSolved({required int winIn, required bool today, required bool hinted});
  void achievementUnlocked(String achievement);
  void levelUp(int level);

  /// The Locker's store cards were shown.
  void storeViewed();

  /// [product] is a stable id: `remove_ads` or `supporter_pack`.
  void purchaseStarted({required String product});
  void purchaseCompleted({required String product});

  /// [reason] is a short code, never a store message.
  void purchaseFailed({required String product, required String reason});
  void restoreCompleted({required bool restored});
}

/// Used in unknown flavors and tests.
class NoopAnalytics implements AppAnalytics {
  const NoopAnalytics();
  @override
  void matchStart(AnalyticsMatch match, {bool rematch = false}) {}
  @override
  void matchEnd(
    AnalyticsMatch match, {
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
    int? durationSeconds,
    int? resets,
    int? boardsWon,
    int? boardsLost,
  }) {}
  @override
  void matchAbandon(AnalyticsMatch match, {required int moves}) {}
  @override
  void rematchVote(AnalyticsMatch match, {required bool accept}) {}
  @override
  void adShown() {}
  @override
  void cosmeticEquipped({required String category, required String item}) {}
  @override
  void cosmeticUnlocked({required String item, required String source}) {}
  @override
  void onboardingComplete() {}
  @override
  void practiceComplete() {}
  @override
  void roomCreated({required String variant, required String timeControl}) {}
  @override
  void roomJoined() {}
  @override
  void inviteShared() {}
  @override
  void puzzleStart({required int winIn, required bool today}) {}
  @override
  void puzzleSolved({required int winIn, required bool today, required bool hinted}) {}
  @override
  void achievementUnlocked(String achievement) {}
  @override
  void levelUp(int level) {}
  @override
  void storeViewed() {}
  @override
  void purchaseStarted({required String product}) {}
  @override
  void purchaseCompleted({required String product}) {}
  @override
  void purchaseFailed({required String product, required String reason}) {}
  @override
  void restoreCompleted({required bool restored}) {}
}

class FirebaseAppAnalytics implements AppAnalytics {
  const FirebaseAppAnalytics();

  void _log(String name, Map<String, Object?> params) {
    // Startup init is async: events fired before Firebase is ready are dropped.
    if (Firebase.apps.isEmpty) return;
    // Analytics takes strings and numbers only: booleans go as 0 or 1.
    final clean = <String, Object>{
      for (final e in params.entries)
        if (e.value case final value?) e.key: value is bool ? (value ? 1 : 0) : value,
    };
    unawaited(
      FirebaseAnalytics.instance.logEvent(name: name, parameters: clean).catchError((Object e) {
        debugPrint('Analytics "$name" failed: $e');
      }),
    );
  }

  @override
  void matchStart(AnalyticsMatch match, {bool rematch = false}) =>
      _log('match_start', {...match.params, 'rematch': rematch});

  @override
  void matchEnd(
    AnalyticsMatch match, {
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
    int? durationSeconds,
    int? resets,
    int? boardsWon,
    int? boardsLost,
  }) => _log('match_end', {
    ...match.params,
    'outcome': outcome.wire,
    'moves': moves,
    'reason': reason?.wire,
    'duration_s': durationSeconds,
    'resets': resets,
    'boards_won': boardsWon,
    'boards_lost': boardsLost,
  });

  @override
  void matchAbandon(AnalyticsMatch match, {required int moves}) =>
      _log('match_abandon', {...match.params, 'moves': moves});

  @override
  void rematchVote(AnalyticsMatch match, {required bool accept}) =>
      _log('rematch_vote', {...match.params, 'accept': accept});

  @override
  void adShown() => _log('ad_shown', {});

  @override
  void cosmeticEquipped({required String category, required String item}) =>
      _log('cosmetic_equipped', {'category': category, 'item': item});

  @override
  void cosmeticUnlocked({required String item, required String source}) =>
      _log('cosmetic_unlocked', {'item': item, 'source': source});

  @override
  void onboardingComplete() => _log('onboarding_complete', {});

  @override
  void practiceComplete() => _log('practice_complete', {});

  @override
  void roomCreated({required String variant, required String timeControl}) =>
      _log('room_created', {'variant': variant, 'time_control': timeControl});

  @override
  void roomJoined() => _log('room_joined', {});

  @override
  void inviteShared() => _log('invite_shared', {});

  @override
  void puzzleStart({required int winIn, required bool today}) =>
      _log('puzzle_start', {'win_in': winIn, 'today': today});

  @override
  void puzzleSolved({required int winIn, required bool today, required bool hinted}) =>
      _log('puzzle_solved', {'win_in': winIn, 'today': today, 'hinted': hinted});

  @override
  void achievementUnlocked(String achievement) => _log('achievement_unlocked', {'achievement': achievement});

  @override
  void levelUp(int level) => _log('level_up', {'level': level});

  @override
  void storeViewed() => _log('store_viewed', {});

  @override
  void purchaseStarted({required String product}) => _log('purchase_started', {'product': product});

  @override
  void purchaseCompleted({required String product}) => _log('purchase_completed', {'product': product});

  @override
  void purchaseFailed({required String product, required String reason}) =>
      _log('purchase_failed', {'product': product, 'reason': reason});

  @override
  void restoreCompleted({required bool restored}) => _log('restore_completed', {'restored': restored});
}

AppAnalytics analyticsForFlavor(String? flavor) =>
    telemetryFlavor(flavor) ? const FirebaseAppAnalytics() : const NoopAnalytics();

/// No-op unless built with a known flavor, so tests never touch Firebase.
final appAnalyticsProvider = Provider<AppAnalytics>((ref) => analyticsForFlavor(appFlavor));
