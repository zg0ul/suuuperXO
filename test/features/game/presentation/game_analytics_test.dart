import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';

import '../../../support/recording_analytics.dart';

class _NullStore extends MatchHistoryStore {
  @override
  Future<void> record(MatchSummary summary) async {}

  @override
  Future<void> remove(String matchId) async {}

  @override
  Future<List<MatchSummary>> load() async => const [];
}

class _TestController extends GameController {
  void force(GameState next) => state = next;
}

BoardState _won(Player p) => BoardState.initial().copyWith(
  status: p == Player.playerOne ? BoardStatus.wonByPlayerOne : BoardStatus.wonByPlayerTwo,
);

/// Player one owns the top-left and top-middle boards and two cells of the top-right one, and must play there:
/// cell 2 wins the game.
GameState _oneMoveFromWin() => GameState.initial().copyWith(
  nextBoardIndex: 2,
  boards: [
    _won(Player.playerOne),
    _won(Player.playerOne),
    BoardState.initial().copyWith(
      cells: [
        for (var c = 0; c < 9; c++) BoardState.initial().cells[c].copyWith(owner: c < 2 ? Player.playerOne : null),
      ],
    ),
    for (var b = 3; b < 9; b++) BoardState.initial(),
  ],
);

void main() {
  late RecordingAnalytics analytics;
  late _TestController controller;

  setUp(() {
    analytics = RecordingAnalytics();
    controller = _TestController();
    final container = ProviderContainer(
      overrides: [
        appAnalyticsProvider.overrideWithValue(analytics),
        matchHistoryStoreProvider.overrideWithValue(_NullStore()),
        gameControllerProvider.overrideWith(() => controller),
      ],
    );
    addTearDown(container.dispose);
    container.read(gameControllerProvider);
  });

  test('a bot match reports its start and the player\'s win', () {
    controller.startGame(timeControl: TimeControl.speed, bot: BotDifficulty.hard);
    controller.force(_oneMoveFromWin());
    controller.makeMove(2, 2);
    expect(analytics.events, [
      'match_start classic turn_15 bot casual hard',
      'match_end classic turn_15 bot casual hard win 1 board_win boards=3-0',
    ]);
  });

  test('a same-device game names the winning mark, since neither side is "you"', () {
    controller.startGame();
    controller.force(_oneMoveFromWin());
    controller.makeMove(2, 2);
    expect(analytics.events.last, 'match_end classic untimed same_device casual x_won 1 board_win boards=3-0');
  });

  test('undoing the winning move and winning again ends the match once', () {
    controller.startGame(bot: BotDifficulty.easy);
    controller.force(_oneMoveFromWin());
    controller
      ..makeMove(2, 2)
      ..undoMove();
    controller.force(_oneMoveFromWin());
    controller.makeMove(2, 2);
    expect(analytics.events.where((e) => e.startsWith('match_end')), hasLength(1));
  });

  test('play again starts a new match, which reports its own end', () {
    controller.startGame(bot: BotDifficulty.easy);
    controller.force(_oneMoveFromWin());
    controller.makeMove(2, 2);
    controller.resetGame();
    controller.force(_oneMoveFromWin());
    controller.makeMove(2, 2);
    expect(analytics.events.where((e) => e.startsWith('match_start')), hasLength(2));
    expect(analytics.events.where((e) => e.startsWith('match_end')), hasLength(2));
  });

  test('a practice game is reported as practice, and a timeout as a timeout loss', () {
    controller.startGame(bot: BotDifficulty.easy, countsInStats: false);
    controller.timeOut();
    expect(analytics.events, [
      'match_start classic untimed bot practice easy',
      'match_end classic untimed bot practice easy loss 0 timeout boards=0-0',
    ]);
  });
}
