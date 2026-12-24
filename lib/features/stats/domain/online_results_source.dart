import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// One finished online match as recorded by the server for this player.
class OnlineResult {
  const OnlineResult({
    required this.matchId,
    required this.completedAt,
    required this.outcome,
    required this.turnSeconds,
    required this.moveCount,
    this.variant = GameVariant.classic,
  });

  final String matchId;
  final DateTime completedAt;
  final MatchOutcome outcome;

  /// The room's turn clock; null means a classic room.
  final int? turnSeconds;
  final int moveCount;

  /// Classic for results stored before variants existed.
  final GameVariant variant;
}

abstract interface class OnlineResultsSource {
  /// Newest-first results, or null when this device has no signed-in online player.
  /// Implementations must not initialize Firebase or sign in when there is no session.
  /// [skip] lets the caller drop already-known match ids before any per-match lookups.
  Future<List<OnlineResult>?> fetchRecent(int limit, {bool Function(String matchId)? skip});
}
