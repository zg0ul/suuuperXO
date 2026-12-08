import 'dart:convert';

import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// Stored match history of [count] finished matches, in the shape Stats persists.
String seededHistory(int count) => jsonEncode([
  for (var i = 0; i < count; i++)
    MatchSummary(
      matchId: 'm$i',
      completedAt: DateTime(2026, 12, 8).subtract(Duration(days: i)),
      mode: GameMode.classic,
      bot: BotDifficulty.medium,
      outcome: i.isEven ? MatchOutcome.win : MatchOutcome.loss,
      moveCount: 40,
    ).toJson(),
]);
