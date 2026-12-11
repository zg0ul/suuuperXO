import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match_recap.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// A finished game with [p1]/[p2] boards won and [marks] cells owned in total (spread over the first board).
GameState _game(GameResult result, {int p1 = 0, int p2 = 0, int marks = 40}) {
  var left = marks;
  BoardState board(BoardStatus status) {
    final cells = [for (var i = 0; i < 9; i++) CellState(owner: left-- > 0 ? Player.playerOne : null)];
    return BoardState(cells: cells, status: status);
  }

  // Marks live on 9 boards of at most 9 cells; any spread gives the same total.
  final statuses = [
    for (var i = 0; i < p1; i++) BoardStatus.wonByPlayerOne,
    for (var i = 0; i < p2; i++) BoardStatus.wonByPlayerTwo,
  ];
  while (statuses.length < 9) {
    statuses.add(BoardStatus.active);
  }
  return GameState.initial().copyWith(result: result, boards: [for (final s in statuses) board(s)]);
}

MatchHeadline _headline(GameState g, {BotDifficulty? bot, bool timedOut = false}) =>
    recapMatch(g, bot: bot, timedOut: timedOut).headline;

void main() {
  const win = GameResult.wonByPlayerOne;
  const lose = GameResult.wonByPlayerTwo;

  group('wins', () {
    test('Hard and Impossible bots make a giant slayer, even on a flawless score', () {
      for (final bot in [BotDifficulty.hard, BotDifficulty.impossible]) {
        expect(_headline(_game(win, p1: 4, p2: 0), bot: bot), MatchHeadline.giantSlayer);
      }
      expect(_headline(_game(win, p1: 4, p2: 0), bot: BotDifficulty.medium), isNot(MatchHeadline.giantSlayer));
    });

    test('the opponent holding no boards is flawless, before speedrun', () {
      expect(_headline(_game(win, p1: 4, p2: 0, marks: 20), bot: BotDifficulty.easy), MatchHeadline.flawless);
      expect(_headline(_game(win, p1: 3, p2: 0), bot: BotDifficulty.easy), MatchHeadline.flawless);
    });

    test('a short win is a speedrun, and the threshold is inclusive', () {
      expect(
        _headline(_game(win, p1: 4, p2: 1, marks: speedrunMoves), bot: BotDifficulty.easy),
        MatchHeadline.speedrun,
      );
      expect(
        _headline(_game(win, p1: 4, p2: 1, marks: speedrunMoves + 1), bot: BotDifficulty.easy),
        isNot(MatchHeadline.speedrun),
      );
    });

    test('winning by one board is a photo finish', () {
      expect(_headline(_game(win, p1: 4, p2: 3), bot: BotDifficulty.easy), MatchHeadline.photoFinish);
    });

    test('anything else is a plain win', () {
      expect(_headline(_game(win, p1: 5, p2: 2), bot: BotDifficulty.medium), MatchHeadline.won);
    });

    test('a Speed win on the clock is called as such', () {
      expect(_headline(_game(win, p1: 3, p2: 0), timedOut: true), MatchHeadline.wonOnTime);
    });
  });

  group('pass and play (no bot)', () {
    test('never says giant slayer; a player two win reads like any other', () {
      expect(_headline(_game(lose, p1: 1, p2: 5)), MatchHeadline.won);
      expect(_headline(_game(lose, p1: 0, p2: 3)), MatchHeadline.flawless);
      expect(_headline(_game(lose, p1: 3, p2: 4)), MatchHeadline.photoFinish);
    });

    test('the winner side and boards are the winner\'s, not player one\'s', () {
      final r = recapMatch(_game(lose, p1: 1, p2: 5));
      expect(r.winner, Player.playerTwo);
      expect((r.winnerBoards, r.loserBoards), (5, 1));
    });
  });

  group('losses to the bot', () {
    test('running out of time is time\'s up, whatever the score', () {
      expect(_headline(_game(lose, p1: 0, p2: 0), bot: BotDifficulty.easy, timedOut: true), MatchHeadline.timesUp);
      expect(_headline(_game(lose, p1: 0, p2: 5), bot: BotDifficulty.easy, timedOut: true), MatchHeadline.timesUp);
    });

    test('losing by three or more boards is tough', () {
      expect(_headline(_game(lose, p1: 1, p2: 4), bot: BotDifficulty.hard), MatchHeadline.toughOne);
      expect(_headline(_game(lose, p1: 0, p2: 3), bot: BotDifficulty.hard), MatchHeadline.toughOne);
    });

    test('losing by one board is so close', () {
      expect(_headline(_game(lose, p1: 3, p2: 4), bot: BotDifficulty.hard), MatchHeadline.soClose);
    });

    test('a two-board loss is a plain loss', () {
      expect(_headline(_game(lose, p1: 2, p2: 4), bot: BotDifficulty.hard), MatchHeadline.lost);
    });
  });

  group('draws', () {
    test('stalemate, with each side\'s boards in player order', () {
      final r = recapMatch(_game(GameResult.tied, p1: 3, p2: 2, marks: 81), bot: BotDifficulty.hard);
      expect(r.headline, MatchHeadline.stalemate);
      expect(r.isDraw, isTrue);
      expect((r.winnerBoards, r.loserBoards), (3, 2));
      expect(r.moves, 81);
    });
  });

  test('counts the marks on the board as moves', () {
    expect(recapMatch(_game(win, p1: 3, p2: 1, marks: 37), bot: BotDifficulty.easy).moves, 37);
  });
}
