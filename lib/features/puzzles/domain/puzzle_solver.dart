import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';

/// Thrown when a search would look at more than [PuzzleSolver.nodeLimit] positions.
class SearchLimitReached implements Exception {
  const SearchLimitReached();
}

/// Exact search for forced game wins: no randomness, no time budget, so every phone gets the same answers.
///
/// "Win within n" means the side to move can win the whole game with at most n of its own moves, whatever the
/// other side plays. A draw or a defender's win is an escape.
class PuzzleSolver {
  PuzzleSolver({this.nodeLimit = defaultNodeLimit});

  static const defaultNodeLimit = 400000;

  /// Counted, not timed, so a search either finishes the same way everywhere or gives up everywhere.
  final int nodeLimit;
  int _nodes = 0;

  int get nodes => _nodes;

  /// Whether the side to move in [p] wins within [n] of its moves.
  bool winsWithin(Position p, int n) {
    final me = p.toMove;
    final moves = p.moves();
    for (final m in moves) {
      if (_after(p, m).result == me) return true;
    }
    if (n <= 1) return false;
    for (final m in moves) {
      final q = _after(p, m);
      if (q.result == 0 && !escapes(q, n - 1)) return true;
    }
    return false;
  }

  /// With the defender to move in [q]: whether some reply avoids losing within [n] more attacker moves.
  bool escapes(Position q, int n) {
    for (final r in q.moves()) {
      final s = _after(q, r);
      if (s.result != 0 || !winsWithin(s, n)) return true;
    }
    return false;
  }

  /// First moves of [p]'s side to move that win within [n]. Stops after [stopAfter] are found.
  List<int> winningMoves(Position p, int n, {int stopAfter = 81}) {
    final me = p.toMove;
    final out = <int>[];
    for (final m in p.moves()) {
      final q = _after(p, m);
      if (q.result == me || (q.result == 0 && n > 1 && !escapes(q, n - 1))) out.add(m);
      if (out.length >= stopAfter) break;
    }
    return out;
  }

  /// The fewest attacker moves (1..[n]) that still win from [p], or null when it does not win within [n].
  int? shortestWin(Position p, int n) {
    for (var k = 1; k <= n; k++) {
      if (winsWithin(p, k)) return k;
    }
    return null;
  }

  /// The defender's most stubborn reply in [q] when the attacker wins within [n]: the one that makes the win
  /// take longest. Ties keep the first in board order, so the answer is the same everywhere.
  int stubbornReply(Position q, int n) {
    final replies = q.moves();
    var best = replies.first;
    var bestLength = -1;
    for (final r in replies) {
      final s = _after(q, r);
      final length = s.result != 0 ? n + 1 : (shortestWin(s, n) ?? n + 1);
      if (length > bestLength) {
        best = r;
        bestLength = length;
      }
    }
    return best;
  }

  Position _after(Position p, int move) {
    if (++_nodes > nodeLimit) throw const SearchLimitReached();
    return p.copy()..play(move);
  }
}
