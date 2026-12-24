import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_solver.dart';

enum PuzzleVerdict {
  /// The move won the game.
  solved,

  /// The move still forces a win in the moves left; [PuzzleJudgement.reply] is the opponent's answer.
  onTrack,

  /// The move lets the opponent escape; [PuzzleJudgement.reply] is a move that shows how, when there is one.
  missed,
}

typedef PuzzleJudgement = ({PuzzleVerdict verdict, int? reply});

/// Judges the player's [move] in [position], where they must win within [movesLeft] of their moves.
///
/// Any move that keeps a forced win counts, not only the generator's: the opponent then answers with the reply that
/// holds out longest. Pure; run it on an isolate, since a weekend puzzle's first move takes a moment to check.
PuzzleJudgement judgeMove(Position position, int move, int movesLeft) {
  final me = position.toMove;
  final after = position.copy()..play(move);
  if (after.result == me) return (verdict: PuzzleVerdict.solved, reply: null);
  if (after.result != 0 || movesLeft <= 1) return (verdict: PuzzleVerdict.missed, reply: _anyReply(after));
  final solver = PuzzleSolver();
  try {
    final escape = _escape(solver, after, movesLeft - 1);
    if (escape != null) return (verdict: PuzzleVerdict.missed, reply: escape);
    return (verdict: PuzzleVerdict.onTrack, reply: solver.stubbornReply(after, movesLeft - 1));
  } on SearchLimitReached {
    // Only a move the generator never had to look at can get here; call it a miss rather than guess.
    return (verdict: PuzzleVerdict.missed, reply: _anyReply(after));
  }
}

/// A winning move for the side to move in [position] within [movesLeft], for Show solution. Null if none.
int? solutionMove(Position position, int movesLeft) {
  try {
    final moves = PuzzleSolver().winningMoves(position, movesLeft, stopAfter: 1);
    return moves.isEmpty ? null : moves.first;
  } on SearchLimitReached {
    return null;
  }
}

int? _escape(PuzzleSolver solver, Position q, int n) {
  for (final r in q.moves()) {
    final s = q.copy()..play(r);
    if (s.result != 0 || !solver.winsWithin(s, n)) return r;
  }
  return null;
}

int? _anyReply(Position q) {
  final moves = q.moves();
  return moves.isEmpty ? null : moves.first;
}
