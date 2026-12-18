import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

typedef BotMove = ({int boardIdx, int cellIdx});

const _lines = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], //
  [0, 3, 6], [1, 4, 7], [2, 5, 8], //
  [0, 4, 8], [2, 4, 6],
];

// Cell/board values: 0 empty or active, 1 player one, 2 player two, 3 tied board.
const _tied = 3;

/// Compact mutable position for fast search. Mirrors [GameRepository]'s rules for every variant;
/// `bot_engine_test.dart` checks the two never disagree on legal moves or results.
class Position {
  Position._(this.cells, this.boards, this.next, this.toMove, this.result, {this.rush});

  /// The empty board, player one to move.
  factory Position.empty({GameVariant variant = GameVariant.classic, ResetRushRules rules = ResetRushRules.standard}) =>
      Position._(Int8List(81), Int8List(9), -1, 1, 0, rush: variant == GameVariant.resetRush ? rules : null);

  factory Position.fromState(GameState state, {ResetRushRules rules = ResetRushRules.standard}) {
    final cells = Int8List(81);
    final boards = Int8List(9);
    for (var b = 0; b < 9; b++) {
      final board = state.boards[b];
      boards[b] = switch (board.status) {
        BoardStatus.active => 0,
        BoardStatus.wonByPlayerOne => 1,
        BoardStatus.wonByPlayerTwo => 2,
        BoardStatus.tied => _tied,
      };
      for (var c = 0; c < 9; c++) {
        cells[b * 9 + c] = switch (board.cells[c].owner) {
          null => 0,
          Player.playerOne => 1,
          Player.playerTwo => 2,
        };
      }
    }
    final result = switch (state.result) {
      GameResult.inProgress => 0,
      GameResult.wonByPlayerOne => 1,
      GameResult.wonByPlayerTwo => 2,
      GameResult.tied => _tied,
    };
    final next = state.nextBoardIndex;
    return Position._(
      cells,
      boards,
      next != null && boards[next] == 0 ? next : -1,
      state.currentPlayer == Player.playerOne ? 1 : 2,
      state.status == GameStatus.playing ? result : _tied,
      rush: state.variant == GameVariant.resetRush ? rules : null,
    );
  }

  final Int8List cells;
  final Int8List boards;
  int next; // -1 = any active board
  int toMove; // 1 or 2
  int result; // 0 in progress, 1/2 winner, 3 tied

  /// Reset Rush settings; null for Classic.
  final ResetRushRules? rush;

  /// The same position as a [GameState], for showing it. Inverse of [Position.fromState].
  GameState toState() {
    Player? owner(int v) => v == 1 ? Player.playerOne : (v == 2 ? Player.playerTwo : null);
    return GameState.initial(variant: rush == null ? GameVariant.classic : GameVariant.resetRush).copyWith(
      boards: [
        for (var b = 0; b < 9; b++)
          BoardState(
            cells: [for (var c = 0; c < 9; c++) CellState(owner: owner(cells[b * 9 + c]))],
            status: switch (boards[b]) {
              1 => BoardStatus.wonByPlayerOne,
              2 => BoardStatus.wonByPlayerTwo,
              _tied => BoardStatus.tied,
              _ => BoardStatus.active,
            },
          ),
      ],
      currentPlayer: toMove == 1 ? Player.playerOne : Player.playerTwo,
      nextBoardIndex: next == -1 ? null : next,
      result: switch (result) {
        1 => GameResult.wonByPlayerOne,
        2 => GameResult.wonByPlayerTwo,
        _tied => GameResult.tied,
        _ => GameResult.inProgress,
      },
    );
  }

  Position copy() => Position._(Int8List.fromList(cells), Int8List.fromList(boards), next, toMove, result, rush: rush);

  /// Legal moves encoded as `board * 9 + cell`.
  List<int> moves() {
    if (result != 0) return <int>[];
    final out = <int>[];
    for (var b = 0; b < 9; b++) {
      if (boards[b] != 0 || (next != -1 && next != b)) continue;
      for (var c = 0; c < 9; c++) {
        if (cells[b * 9 + c] == 0) out.add(b * 9 + c);
      }
    }
    return out;
  }

  void play(int move) {
    final b = move ~/ 9;
    final c = move % 9;
    cells[move] = toMove;
    final status = _boardStatus(b);
    boards[b] = status;
    result = _gameResult();
    final rules = rush;
    // Reset Rush: a capture that does not win clears every board nobody owns, tied ones too.
    final resets = rules != null && (status == 1 || status == 2) && (result == 0 || !_decidedOnBoards);
    if (resets) {
      for (var o = 0; o < 9; o++) {
        if (boards[o] == 0 || boards[o] == _tied) {
          boards[o] = 0;
          cells.fillRange(o * 9, o * 9 + 9, 0);
        }
      }
      result = _gameResult();
    }
    next = resets && rules.routing == ResetRouting.free ? -1 : (boards[c] == 0 ? c : -1);
    toMove = 3 - toMove;
  }

  /// Set by [_gameResult]: the result came from a line or a majority, not from running out of open boards.
  bool _decidedOnBoards = false;

  int _boardStatus(int b) {
    final base = b * 9;
    for (final [x, y, z] in _lines) {
      final owner = cells[base + x];
      if (owner != 0 && owner == cells[base + y] && owner == cells[base + z]) return owner;
    }
    for (var c = 0; c < 9; c++) {
      if (cells[base + c] == 0) return 0;
    }
    return _tied;
  }

  int _gameResult() {
    _decidedOnBoards = true;
    for (final [x, y, z] in _lines) {
      final owner = boards[x];
      if ((owner == 1 || owner == 2) && owner == boards[y] && owner == boards[z]) return owner;
    }
    var one = 0;
    var two = 0;
    var open = false;
    for (final status in boards) {
      if (status == 1) one++;
      if (status == 2) two++;
      if (status == 0) open = true;
    }
    final majority = rush?.majority;
    if (majority != null) {
      if (one >= majority) return 1;
      if (two >= majority) return 2;
    }
    _decidedOnBoards = false;
    if (open) return 0;
    // No open board: Classic is a draw; Reset Rush goes to the player with more boards.
    if (rush != null && one != two) return one > two ? 1 : 2;
    return _tied;
  }
}

/// How much thinking each difficulty gets. Easy is mostly random by design.
({double randomness, int iterations, Duration budget}) _settings(BotDifficulty difficulty) => switch (difficulty) {
  BotDifficulty.easy => (randomness: 0.7, iterations: 200, budget: const Duration(milliseconds: 100)),
  BotDifficulty.medium => (randomness: 0.15, iterations: 1500, budget: const Duration(milliseconds: 300)),
  BotDifficulty.hard => (randomness: 0, iterations: 8000, budget: const Duration(milliseconds: 700)),
  BotDifficulty.impossible => (randomness: 0, iterations: 1 << 30, budget: const Duration(milliseconds: 1200)),
};

/// Picks a move for the side to move in [position]. Pure and synchronous;
/// pass [random] for deterministic tests.
BotMove? chooseBotMove(Position position, BotDifficulty difficulty, {Random? random}) {
  final rng = random ?? Random();
  final legal = position.moves();
  if (legal.isEmpty) return null;

  // Never miss an immediate game win, even on easy.
  for (final move in legal) {
    final probe = position.copy()..play(move);
    if (probe.result == position.toMove) return (boardIdx: move ~/ 9, cellIdx: move % 9);
  }

  final settings = _settings(difficulty);
  final move = rng.nextDouble() < settings.randomness
      ? legal[rng.nextInt(legal.length)]
      : _mcts(position, settings.iterations, settings.budget, rng);
  return (boardIdx: move ~/ 9, cellIdx: move % 9);
}

/// Runs [chooseBotMove] on a background isolate so search never blocks frames.
Future<BotMove?> chooseBotMoveAsync(GameState state, BotDifficulty difficulty) {
  final position = Position.fromState(state);
  return Isolate.run(() => chooseBotMove(position, difficulty));
}

class _Node {
  _Node(this.move, this.parent, this.mover, this.untried);

  final int move;
  final _Node? parent;
  final int mover; // player who made [move]
  final List<int> untried;
  final children = <_Node>[];
  double wins = 0;
  int visits = 0;

  _Node select() {
    final logN = log(visits);
    var best = children.first;
    var bestScore = double.negativeInfinity;
    for (final child in children) {
      // UCT: exploit win rate, explore rarely-visited moves (c = √2).
      final score = child.wins / child.visits + sqrt(2 * logN / child.visits);
      if (score > bestScore) {
        bestScore = score;
        best = child;
      }
    }
    return best;
  }
}

/// Monte Carlo Tree Search: grow a tree of promising lines, scoring each by
/// random playouts, and return the most-visited root move.
// ponytail: uniform random playouts; add playout heuristics (block/take board wins) if Impossible needs more strength.
int _mcts(Position root, int iterations, Duration budget, Random rng) {
  final tree = _Node(-1, null, 3 - root.toMove, root.moves()..shuffle(rng));
  final watch = Stopwatch()..start();

  for (var i = 0; i < iterations && watch.elapsed < budget; i++) {
    var node = tree;
    final pos = root.copy();

    while (node.untried.isEmpty && node.children.isNotEmpty) {
      node = node.select();
      pos.play(node.move);
    }

    if (node.untried.isNotEmpty) {
      final move = node.untried.removeLast();
      final mover = pos.toMove;
      pos.play(move);
      final child = _Node(move, node, mover, pos.moves()..shuffle(rng));
      node.children.add(child);
      node = child;
    }

    while (pos.result == 0) {
      final moves = pos.moves();
      pos.play(moves[rng.nextInt(moves.length)]);
    }

    for (_Node? n = node; n != null; n = n.parent) {
      n.visits++;
      if (pos.result == n.mover) {
        n.wins += 1;
      } else if (pos.result == _tied) {
        n.wins += 0.5;
      }
    }
  }

  var best = tree.children.first;
  for (final child in tree.children) {
    if (child.visits > best.visits) best = child;
  }
  return best.move;
}
