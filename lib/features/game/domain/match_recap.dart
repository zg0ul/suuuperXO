import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// Which headline a finished match earns. Picked by [recapMatch] from the real match numbers only.
enum MatchHeadline {
  // Wins, and neutral pass-and-play results.
  giantSlayer,
  flawless,
  speedrun,
  photoFinish,
  wonOnTime,
  won,
  // Losses against the bot.
  timesUp,
  soClose,
  toughOne,
  lost,
  // No winner.
  stalemate,
}

/// A win in at most this many moves counts as a speedrun (a typical game runs 40+).
const speedrunMoves = 35;

/// A loss by at least this many boards is "tough".
const toughLossMargin = 3;

/// The bot plays O; the human is player one. Mirrors `botPlayer` in the game controller.
const _botSide = Player.playerTwo;

class MatchRecap {
  const MatchRecap({
    required this.headline,
    required this.winner,
    required this.moves,
    required this.winnerBoards,
    required this.loserBoards,
    required this.timedOut,
  });

  final MatchHeadline headline;

  /// Null for a draw.
  final Player? winner;
  final int moves;

  /// Small boards the winner took. For a draw, player one's boards.
  final int winnerBoards;

  /// Small boards the other side took. For a draw, player two's boards.
  final int loserBoards;
  final bool timedOut;

  bool get isDraw => winner == null;
}

/// Moves played so far. Reset Rush clears marks, so it keeps its own count; Classic's marks are its moves.
int movesPlayed(GameState g) => g.variant == GameVariant.classic
    ? g.boards.fold(0, (sum, b) => sum + b.cells.where((c) => c.owner != null).length)
    : g.moveCount;

/// Whether [player] has played at least once.
bool hasMarks(GameState g, Player player) => g.boards.any((b) => b.cells.any((c) => c.owner == player));

/// The mover may pick any open board (no constraint, or sent to a finished board), after the opening move.
bool isFreeMove(GameState g) =>
    g.result == GameResult.inProgress &&
    movesPlayed(g) > 0 &&
    (g.nextBoardIndex == null || g.boards[g.nextBoardIndex!].status != BoardStatus.active);

int _boardsWon(GameState g, BoardStatus status) => g.boards.where((b) => b.status == status).length;

/// Summarises a finished [g]. With a [bot] the human is player one and the headline speaks to them
/// ("Giant slayer!", "Tough one."); without one the result is neutral, since both sides are people.
MatchRecap recapMatch(GameState g, {BotDifficulty? bot, bool timedOut = false}) {
  final p1 = _boardsWon(g, BoardStatus.wonByPlayerOne);
  final p2 = _boardsWon(g, BoardStatus.wonByPlayerTwo);
  final moves = movesPlayed(g);
  final winner = switch (g.result) {
    GameResult.wonByPlayerOne => Player.playerOne,
    GameResult.wonByPlayerTwo => Player.playerTwo,
    _ => null,
  };

  MatchRecap recap(MatchHeadline h, int winnerBoards, int loserBoards) => MatchRecap(
    headline: h,
    winner: winner,
    moves: moves,
    winnerBoards: winnerBoards,
    loserBoards: loserBoards,
    timedOut: timedOut,
  );

  if (winner == null) return recap(MatchHeadline.stalemate, p1, p2);

  final w = winner == Player.playerOne ? p1 : p2;
  final l = winner == Player.playerOne ? p2 : p1;
  final margin = w - l;

  if (bot != null && winner == _botSide) {
    final h = timedOut
        ? MatchHeadline.timesUp
        : margin >= toughLossMargin
        ? MatchHeadline.toughOne
        : margin <= 1
        ? MatchHeadline.soClose
        : MatchHeadline.lost;
    return recap(h, w, l);
  }

  final h = timedOut
      ? MatchHeadline.wonOnTime
      : bot == BotDifficulty.hard || bot == BotDifficulty.impossible
      ? MatchHeadline.giantSlayer
      : l == 0
      ? MatchHeadline.flawless
      : moves <= speedrunMoves
      ? MatchHeadline.speedrun
      : margin == 1
      ? MatchHeadline.photoFinish
      : MatchHeadline.won;
  return recap(h, w, l);
}
