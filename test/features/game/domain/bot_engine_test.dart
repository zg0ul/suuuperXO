import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

final _repo = GameRepository();

List<int> _repoMoves(GameState state) => [
  for (var b = 0; b < 9; b++)
    for (var c = 0; c < 9; c++)
      if (_repo.isValidMove(state, b, c)) b * 9 + c,
];

GameState _play(GameState state, BotMove move) => _repo.makeMove(state, move.boardIdx, move.cellIdx);

void main() {
  for (final variant in GameVariant.values) {
    test('bot rules match GameRepository across random ${variant.name} games', () {
      _randomGamesAgree(variant, Random(7));
    });
  }

  test('a Reset Rush bot takes an immediate majority win', () {
    // O holds four boards with no line; capturing the left-middle board's last cell makes five.
    var state = GameState.initial(variant: GameVariant.resetRush);
    final boards = [...state.boards];
    for (final (index, status) in [
      (0, BoardStatus.wonByPlayerTwo),
      (1, BoardStatus.wonByPlayerTwo),
      (2, BoardStatus.wonByPlayerOne),
      (4, BoardStatus.wonByPlayerOne),
      (5, BoardStatus.wonByPlayerTwo),
      (7, BoardStatus.wonByPlayerTwo),
      (8, BoardStatus.wonByPlayerOne),
    ]) {
      boards[index] = boards[index].copyWith(status: status);
    }
    boards[3] = BoardState(
      cells: [for (var c = 0; c < 9; c++) CellState(owner: c == 1 || c == 2 ? Player.playerTwo : null)],
      status: BoardStatus.active,
    );
    state = state.copyWith(boards: boards, currentPlayer: Player.playerTwo, nextBoardIndex: 3);
    for (final difficulty in BotDifficulty.values) {
      expect(chooseBotMove(Position.fromState(state), difficulty, random: Random(1)), (boardIdx: 3, cellIdx: 0));
    }
  });

  test('takes an immediate game win on every difficulty', () {
    final rng = Random(3);
    var found = 0;
    while (found < 20) {
      var state = GameState.initial();
      while (state.result == GameResult.inProgress) {
        final pos = Position.fromState(state);
        final winning = {
          for (final m in pos.moves())
            if ((pos.copy()..play(m)).result == pos.toMove) (boardIdx: m ~/ 9, cellIdx: m % 9),
        };
        if (winning.isNotEmpty) {
          found++;
          for (final difficulty in BotDifficulty.values) {
            expect(winning, contains(chooseBotMove(pos, difficulty, random: rng)), reason: difficulty.name);
          }
        }
        final legal = pos.moves();
        final move = legal[rng.nextInt(legal.length)];
        state = _repo.makeMove(state, move ~/ 9, move % 9);
      }
    }
  });

  test('medium bot beats a random player', () {
    var wins = 0;
    for (var game = 0; game < 6; game++) {
      final rng = Random(game);
      var state = GameState.initial();
      while (state.result == GameResult.inProgress) {
        if (state.currentPlayer == Player.playerTwo) {
          state = _play(state, chooseBotMove(Position.fromState(state), BotDifficulty.medium, random: rng)!);
        } else {
          final legal = _repoMoves(state);
          final move = legal[rng.nextInt(legal.length)];
          state = _repo.makeMove(state, move ~/ 9, move % 9);
        }
      }
      if (state.result == GameResult.wonByPlayerTwo) wins++;
    }
    expect(wins, greaterThanOrEqualTo(5));
  });
}

void _randomGamesAgree(GameVariant variant, Random rng) {
  for (var game = 0; game < 200; game++) {
    var state = GameState.initial(variant: variant);
    final pos = Position.fromState(state);
    while (true) {
      final legal = _repoMoves(state);
      expect(pos.moves(), legal);
      if (legal.isEmpty) break;
      final move = legal[rng.nextInt(legal.length)];
      state = _repo.makeMove(state, move ~/ 9, move % 9);
      pos.play(move);
      final expected = Position.fromState(state);
      expect(pos.cells, expected.cells);
      expect(pos.boards, expected.boards);
      expect((pos.next, pos.toMove, pos.result), (expected.next, expected.toMove, expected.result));
    }
  }
}
