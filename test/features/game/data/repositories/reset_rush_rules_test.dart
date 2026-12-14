import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// Properties every Reset Rush game must keep, checked over many random legal games. The exact cases live in
/// test/fixtures/game_rules.json, which the server's rules pass too.
void main() {
  final repo = GameRepository();

  List<(int, int)> legal(GameState state) => [
    for (var b = 0; b < 9; b++)
      for (var c = 0; c < 9; c++)
        if (repo.isValidMove(state, b, c)) (b, c),
  ];

  bool captured(BoardStatus status) => status == BoardStatus.wonByPlayerOne || status == BoardStatus.wonByPlayerTwo;

  test('random Reset Rush games keep every rule and always end', () {
    final rng = Random(42);
    final lengths = <int>[];
    for (var game = 0; game < 400; game++) {
      var state = GameState.initial(variant: GameVariant.resetRush);
      final seen = <String>{};
      while (state.result == GameResult.inProgress) {
        final moves = legal(state);
        // A game in progress always has a move: a capture reopens tied boards rather than leaving none.
        expect(moves, isNotEmpty);
        final (board, cell) = moves[rng.nextInt(moves.length)];
        final before = state;
        state = repo.makeMove(state, board, cell);

        expect(state.moveCount, before.moveCount + 1);
        // A captured board never changes hands or reopens.
        for (var i = 0; i < 9; i++) {
          if (captured(before.boards[i].status)) expect(state.boards[i], before.boards[i]);
        }
        final capturedNow = !captured(before.boards[board].status) && captured(state.boards[board].status);
        if (capturedNow && state.result == GameResult.inProgress) {
          expect(state.resets, before.resets + 1);
          expect(state.nextBoardIndex, isNull, reason: 'the player who lost a board picks where to restart');
          for (var i = 0; i < 9; i++) {
            if (!captured(state.boards[i].status)) {
              expect(state.boards[i], BoardState.initial(), reason: 'board $i is cleared and open again');
            }
          }
        } else {
          expect(state.resets, before.resets);
        }
        // Captured boards only grow and marks only grow between captures, so no position can come back.
        final key = state.boards.map((b) => '${b.status.index}${b.cells.map((c) => c.owner?.index ?? 2).join()}');
        expect(seen.add('${key.join()}${state.currentPlayer.index}'), isTrue);
      }
      final one = state.boards.where((b) => b.status == BoardStatus.wonByPlayerOne).length;
      final two = state.boards.where((b) => b.status == BoardStatus.wonByPlayerTwo).length;
      switch (state.reason) {
        case ResultReason.majority:
          expect(max(one, two), ResetRushRules.standard.majority);
        case ResultReason.mostBoards:
          expect(one, isNot(two));
        case ResultReason.boardsFull:
          expect(state.result, GameResult.tied);
        case ResultReason.line:
          expect(state.result, isNot(GameResult.tied));
        case null:
          fail('a finished board result has a reason');
      }
      lengths.add(state.moveCount);
    }
    // Each capture adds a permanent board and five end it, so even random play stays well short of the 9 x 81 bound.
    expect(lengths.reduce(max), lessThan(400));
  });

  test('Classic never clears a board and keeps its old result rules', () {
    final rng = Random(5);
    for (var game = 0; game < 200; game++) {
      var state = GameState.initial();
      while (state.result == GameResult.inProgress) {
        final moves = legal(state);
        final (board, cell) = moves[rng.nextInt(moves.length)];
        final before = state;
        state = repo.makeMove(state, board, cell);
        final marks = state.boards.expand((b) => b.cells).where((c) => c.owner != null).length;
        expect(marks, state.moveCount, reason: 'no mark ever disappears in Classic');
        expect(state.resets, 0);
        expect(state.reason == ResultReason.majority || state.reason == ResultReason.mostBoards, isFalse);
        expect(before.boards.where((b) => captured(b.status)).every(state.boards.contains), isTrue);
      }
    }
  });

  test('a captured board stays won after a reset clears the rest', () {
    // X has the top-left board; O is about to capture the centre and wipe the top-middle marks.
    final start = GameState.initial(variant: GameVariant.resetRush).copyWith(
      currentPlayer: Player.playerTwo,
      nextBoardIndex: 4,
      boards: [
        BoardState.initial().copyWith(status: BoardStatus.wonByPlayerOne),
        BoardState(
          cells: [for (var c = 0; c < 9; c++) CellState(owner: c == 0 ? Player.playerOne : null)],
          status: BoardStatus.active,
        ),
        for (var b = 2; b < 4; b++) BoardState.initial(),
        BoardState(
          cells: [for (var c = 0; c < 9; c++) CellState(owner: c < 2 ? Player.playerTwo : null)],
          status: BoardStatus.active,
        ),
        for (var b = 5; b < 9; b++) BoardState.initial(),
      ],
    );
    final after = repo.makeMove(start, 4, 2);
    expect(after.boards[0].status, BoardStatus.wonByPlayerOne);
    expect(after.boards[4].status, BoardStatus.wonByPlayerTwo);
    expect(after.boards[1], BoardState.initial());
    expect(after.resets, 1);
    expect(after.nextBoardIndex, isNull);
  });

  test('the forced-routing option sends the next player to the captured cell', () {
    final forced = GameRepository(resetRush: const ResetRushRules(routing: ResetRouting.forced));
    final start = GameState.initial(variant: GameVariant.resetRush).copyWith(
      nextBoardIndex: 4,
      boards: [
        for (var b = 0; b < 4; b++) BoardState.initial(),
        BoardState(
          cells: [for (var c = 0; c < 9; c++) CellState(owner: c == 3 || c == 4 ? Player.playerOne : null)],
          status: BoardStatus.active,
        ),
        for (var b = 5; b < 9; b++) BoardState.initial(),
      ],
    );
    expect(forced.makeMove(start, 4, 5).nextBoardIndex, 5);
    expect(repo.makeMove(start, 4, 5).nextBoardIndex, isNull);
  });
}
