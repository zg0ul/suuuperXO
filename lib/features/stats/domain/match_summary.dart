import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

enum MatchOutcome { win, loss, draw }

/// A finished local game, from player one's perspective. [bot] is null for same-device games.
class MatchSummary {
  final String matchId;
  final DateTime completedAt;
  final GameMode mode;
  final BotDifficulty? bot;
  final MatchOutcome outcome;
  final int moveCount;

  const MatchSummary({
    required this.matchId,
    required this.completedAt,
    required this.mode,
    required this.bot,
    required this.outcome,
    required this.moveCount,
  });

  Map<String, Object?> toJson() => {
    'matchId': matchId,
    'completedAt': completedAt.toIso8601String(),
    'mode': mode.name,
    'bot': bot?.name,
    'outcome': outcome.name,
    'moveCount': moveCount,
  };

  factory MatchSummary.fromJson(Map<String, Object?> json) => MatchSummary(
    matchId: json['matchId']! as String,
    completedAt: DateTime.parse(json['completedAt']! as String),
    mode: GameMode.values.byName(json['mode']! as String),
    bot: json['bot'] == null ? null : BotDifficulty.values.byName(json['bot']! as String),
    outcome: MatchOutcome.values.byName(json['outcome']! as String),
    moveCount: json['moveCount']! as int,
  );
}
