import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

void main() {
  final fixtures = jsonDecode(File('test/fixtures/game_rules.json').readAsStringSync()) as List<dynamic>;
  for (final raw in fixtures) {
    final fixture = raw as Map<String, dynamic>;
    test(fixture['name'] as String, () {
      final before = fixture['before'] as Map<String, dynamic>;
      final move = fixture['move'] as Map<String, dynamic>;
      final boardIndex = move['board'] as int;
      final cellIndex = move['cell'] as int;
      final repository = GameRepository(resetRush: _rules(fixture['rules']));
      // The app cannot even hold a board of a variant it does not know: it is never played as Classic.
      if (GameVariant.fromWire(before['variant']) == null) {
        expect(fixture['illegal'], isTrue);
        return;
      }
      final state = _fromWire(before);

      final isLegal = repository.isValidMove(state, boardIndex, cellIndex);
      if (fixture['illegal'] == true) {
        expect(isLegal, isFalse);
      } else {
        expect(isLegal, isTrue);
        final result = repository.makeMove(state, boardIndex, cellIndex);
        expect(_toWire(result, boardIndex, cellIndex), equals(fixture['after']));
      }
    });
  }
}

GameState _fromWire(Map<String, dynamic> wire) {
  final cells = wire['cells'] as List<dynamic>;
  final statuses = wire['boards'] as List<dynamic>;
  final boards = List<BoardState>.generate(9, (board) {
    final status = switch (statuses[board]) {
      'X' => BoardStatus.wonByPlayerOne,
      'O' => BoardStatus.wonByPlayerTwo,
      'draw' => BoardStatus.tied,
      _ => BoardStatus.active,
    };
    return BoardState(
      cells: List<CellState>.generate(9, (cell) {
        final owner = cells[board * 9 + cell];
        return CellState(
          owner: owner == 'X'
              ? Player.playerOne
              : owner == 'O'
              ? Player.playerTwo
              : null,
        );
      }),
      status: status,
    );
  });
  final winner = wire['winner'];
  final variant = GameVariant.fromWire(wire['variant'])!;
  return GameState(
    boards: boards,
    currentPlayer: wire['turn'] == 'X' ? Player.playerOne : Player.playerTwo,
    nextBoardIndex: wire['nextBoard'] as int?,
    status: winner == null ? GameStatus.playing : GameStatus.abandoned,
    result: switch (winner) {
      'X' => GameResult.wonByPlayerOne,
      'O' => GameResult.wonByPlayerTwo,
      'draw' => GameResult.tied,
      _ => GameResult.inProgress,
    },
    createdAt: DateTime.utc(2026),
    lastMoveAt: null,
    variant: variant,
    moveCount: wire['moves'] as int? ?? 0,
    resets: wire['resets'] as int? ?? 0,
  );
}

ResetRushRules _rules(Object? wire) {
  if (wire == null) return ResetRushRules.standard;
  final rules = wire as Map<String, dynamic>;
  return ResetRushRules(
    routing: rules['routing'] == 'forced' ? ResetRouting.forced : ResetRouting.free,
    majority: rules['majority'] as int?,
  );
}

Map<String, dynamic> _toWire(GameState state, int boardIndex, int cellIndex) {
  final cells = state.boards
      .expand(
        (board) => board.cells.map((cell) {
          return cell.owner == Player.playerOne
              ? 'X'
              : cell.owner == Player.playerTwo
              ? 'O'
              : null;
        }),
      )
      .toList();
  return {
    'cells': cells,
    'boards': state.boards
        .map(
          (board) => switch (board.status) {
            BoardStatus.wonByPlayerOne => 'X',
            BoardStatus.wonByPlayerTwo => 'O',
            BoardStatus.tied => 'draw',
            BoardStatus.active => 'open',
          },
        )
        .toList(),
    'turn': state.currentPlayer == Player.playerOne ? 'X' : 'O',
    'nextBoard': state.nextBoardIndex,
    'winner': switch (state.result) {
      GameResult.wonByPlayerOne => 'X',
      GameResult.wonByPlayerTwo => 'O',
      GameResult.tied => 'draw',
      GameResult.inProgress => null,
    },
    'lastMove': {'board': boardIndex, 'cell': cellIndex},
    // Classic's wire never carries these; Reset Rush's always does.
    if (state.variant != GameVariant.classic) ...{
      'variant': state.variant.wire,
      'moves': state.moveCount,
      'resets': state.resets,
      'decidedBy': switch (state.reason) {
        null => null,
        ResultReason.line => 'line',
        ResultReason.majority => 'majority',
        ResultReason.mostBoards => 'most_boards',
        ResultReason.boardsFull => 'boards_full',
      },
    },
  };
}
