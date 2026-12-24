import 'package:suuuperxo/core/telemetry/app_analytics.dart';

/// Keeps every analytics call as a readable line, e.g. `match_end classic untimed bot casual hard win 41 board_win`.
class RecordingAnalytics implements AppAnalytics {
  final events = <String>[];

  static List<String> _match(AnalyticsMatch m) => [
    m.variant,
    m.timeControl,
    m.opponent.wire,
    m.matchType,
    ?m.difficulty,
  ];

  @override
  void matchStart(AnalyticsMatch match, {bool rematch = false}) =>
      events.add(['match_start', ..._match(match), if (rematch) 'rematch'].join(' '));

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
  }) => events.add(
    [
      'match_end',
      ..._match(match),
      outcome.wire,
      '$moves',
      ?reason?.wire,
      if (resets != null) 'resets=$resets',
      if (boardsWon != null) 'boards=$boardsWon-$boardsLost',
    ].join(' '),
  );

  @override
  void matchAbandon(AnalyticsMatch match, {required int moves}) =>
      events.add(['match_abandon', ..._match(match), '$moves'].join(' '));

  @override
  void rematchVote(AnalyticsMatch match, {required bool accept}) =>
      events.add(['rematch_vote', ..._match(match), '$accept'].join(' '));

  @override
  void adShown() => events.add('ad_shown');

  @override
  void cosmeticEquipped({required String category, required String item}) =>
      events.add('cosmetic_equipped $category $item');

  @override
  void cosmeticUnlocked({required String item, required String source}) =>
      events.add('cosmetic_unlocked $item $source');

  @override
  void onboardingComplete() => events.add('onboarding_complete');

  @override
  void practiceComplete() => events.add('practice_complete');

  @override
  void roomCreated({required String variant, required String timeControl}) =>
      events.add('room_created $variant $timeControl');

  @override
  void roomJoined() => events.add('room_joined');

  @override
  void inviteShared() => events.add('invite_shared');

  @override
  void puzzleStart({required int winIn, required bool today}) => events.add('puzzle_start $winIn $today');

  @override
  void puzzleSolved({required int winIn, required bool today, required bool hinted}) =>
      events.add('puzzle_solved $winIn $today $hinted');

  @override
  void achievementUnlocked(String achievement) => events.add('achievement_unlocked $achievement');

  @override
  void levelUp(int level) => events.add('level_up $level');

  @override
  void storeViewed() => events.add('store_viewed');

  @override
  void purchaseStarted({required String product}) => events.add('purchase_started $product');

  @override
  void purchaseCompleted({required String product}) => events.add('purchase_completed $product');

  @override
  void purchaseFailed({required String product, required String reason}) =>
      events.add('purchase_failed $product $reason');

  @override
  void restoreCompleted({required bool restored}) => events.add('restore_completed $restored');
}
