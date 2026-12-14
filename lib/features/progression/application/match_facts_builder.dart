import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// Facts about a finished local game, replaying [moves] through the rules to see when each board was captured.
/// [finalPosition] decides the outcome, so a timeout counts even though no move ended the game. The player is
/// player one (against the bot, or X on a shared phone).
MatchFacts localMatchFacts({
  required List<({int boardIdx, int cellIdx})> moves,
  required GameState finalPosition,
  required BotDifficulty? bot,
  GameRepository? rules,
}) {
  final repo = rules ?? GameRepository();
  final tracker = CaptureTracker(Player.playerOne);
  var position = GameState.initial(variant: finalPosition.variant);
  tracker.observe(position);
  for (final m in moves) {
    position = repo.makeMove(position, m.boardIdx, m.cellIdx);
    tracker.observe(position);
  }
  return MatchFacts.fromPosition(
    finalPosition,
    me: Player.playerOne,
    opponent: bot == null ? OpponentKind.sameDevice : OpponentKind.bot,
    bot: bot,
    outcome: switch (finalPosition.result) {
      GameResult.wonByPlayerOne => MatchOutcome.win,
      GameResult.wonByPlayerTwo => MatchOutcome.loss,
      _ => MatchOutcome.draw,
    },
    moveCount: moves.length,
    captures: tracker.captures,
  );
}
