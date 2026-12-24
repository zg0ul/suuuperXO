import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/progression/application/match_facts_builder.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

import 'scripted_games.dart';

GameState _play(List<ScriptedMove> moves) {
  final repo = GameRepository();
  var g = GameState.initial();
  for (final m in moves) {
    g = repo.makeMove(g, m.boardIdx, m.cellIdx);
  }
  return g;
}

GameState _withCaptured(Map<int, Player> owners, {int moveCount = 0}) => GameState.initial().copyWith(
  moveCount: moveCount,
  boards: [
    for (var i = 0; i < 9; i++)
      BoardState.initial().copyWith(
        status: switch (owners[i]) {
          Player.playerOne => BoardStatus.wonByPlayerOne,
          Player.playerTwo => BoardStatus.wonByPlayerTwo,
          null => BoardStatus.active,
        },
      ),
  ],
);

void main() {
  group('CaptureTracker', () {
    test('follows captures in order from the first move', () {
      final t = CaptureTracker(Player.playerTwo)
        ..observe(GameState.initial())
        ..observe(_withCaptured({4: Player.playerOne}, moveCount: 12))
        ..observe(_withCaptured({4: Player.playerOne}, moveCount: 13))
        ..observe(_withCaptured({4: Player.playerOne, 0: Player.playerTwo}, moveCount: 20));
      expect(t.captures, const [Capture(board: 4, mine: false, move: 12), Capture(board: 0, mine: true, move: 20)]);
    });

    test('a match first seen with captures already made has no known order', () {
      final t = CaptureTracker(Player.playerOne)
        ..observe(_withCaptured({4: Player.playerTwo}, moveCount: 20))
        ..observe(_withCaptured({4: Player.playerTwo, 0: Player.playerOne}, moveCount: 22));
      expect(t.captures, isNull);
    });

    test('a match first seen mid-way but before any capture keeps its order', () {
      final t = CaptureTracker(Player.playerOne)
        ..observe(GameState.initial().copyWith(moveCount: 9))
        ..observe(_withCaptured({1: Player.playerOne}, moveCount: 14));
      expect(t.captures, const [Capture(board: 1, mine: true, move: 14)]);
    });

    test('two captures arriving together lose the order', () {
      final t = CaptureTracker(Player.playerOne)
        ..observe(GameState.initial())
        ..observe(_withCaptured({1: Player.playerOne, 2: Player.playerTwo}, moveCount: 30));
      expect(t.captures, isNull);
    });
  });

  group('localMatchFacts', () {
    test('replays a comeback: two boards down, then three in a column', () {
      final end = _play(comebackWin);
      expect(end.result, GameResult.wonByPlayerOne, reason: 'the scripted game is legal and X wins');
      final facts = localMatchFacts(moves: comebackWin, finalPosition: end, bot: BotDifficulty.hard);
      expect(facts.opponent, OpponentKind.bot);
      expect(facts.outcome, MatchOutcome.win);
      expect(facts.moveCount, 55);
      expect(facts.captures!.map((c) => (c.board, c.mine)), [(4, false), (2, false), (0, true), (3, true), (6, true)]);
      expect(facts.wasBehindTwoToNothing, isTrue);
      expect((facts.boardsWon, facts.boardsLost, facts.capturedCenter), (3, 2, false));
    });

    test('replays a flawless win through the center', () {
      final end = _play(flawlessCenterWin);
      expect(end.result, GameResult.wonByPlayerOne);
      final facts = localMatchFacts(moves: flawlessCenterWin, finalPosition: end, bot: null);
      expect(facts.opponent, OpponentKind.sameDevice);
      expect((facts.lostABoard, facts.capturedCenter, facts.wasBehindTwoToNothing), (false, true, false));
    });

    test('a timeout decides the outcome even though no move ended the game', () {
      final moves = comebackWin.take(12).toList();
      final end = _play(moves).copyWith(result: GameResult.wonByPlayerTwo);
      final facts = localMatchFacts(moves: moves, finalPosition: end, bot: BotDifficulty.easy);
      expect((facts.outcome, facts.moveCount), (MatchOutcome.loss, 12));
    });
  });
}
