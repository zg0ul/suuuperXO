import 'package:suuuperxo/core/telemetry/app_analytics.dart';

/// Keeps every analytics call as a readable line, e.g. `match_end classic bot win 41 board_win`.
class RecordingAnalytics implements AppAnalytics {
  final events = <String>[];

  @override
  void matchStart({required String mode, required AnalyticsOpponent opponent, String? difficulty}) =>
      events.add(['match_start', mode, opponent.wire, ?difficulty].join(' '));

  @override
  void matchEnd({
    required String mode,
    required AnalyticsOpponent opponent,
    required AnalyticsOutcome outcome,
    required int moves,
    AnalyticsEndReason? reason,
  }) => events.add(['match_end', mode, opponent.wire, outcome.wire, '$moves', ?reason?.wire].join(' '));

  @override
  void adShown() => events.add('ad_shown');

  @override
  void themeApplied(String theme) => events.add('theme_applied $theme');

  @override
  void onboardingComplete() => events.add('onboarding_complete');

  @override
  void practiceComplete() => events.add('practice_complete');

  @override
  void roomCreated({required String mode}) => events.add('room_created $mode');

  @override
  void roomJoined() => events.add('room_joined');

  @override
  void inviteShared() => events.add('invite_shared');
}
