import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

final _repo = GameRepository();

List<int> _repoMoves(GameState state) => [
  for (var b = 0; b < 9; b++)
    for (var c = 0; c < 9; c++)
      if (_repo.isValidMove(state, b, c)) b * 9 + c,
];

GameState _play(GameState state, BotMove move) => _repo.makeMove(state, move.boardIdx, move.cellIdx);

void main() {
  test('bot rules match GameRepository across random games', () {
    final rng = Random(7);
    for (var game = 0; game < 200; game++) {
      var state = GameState.initial();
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
