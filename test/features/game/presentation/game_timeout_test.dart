import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _FakeStore extends MatchHistoryStore {
  final recorded = <MatchSummary>[];

  @override
  Future<void> record(MatchSummary summary) async => recorded.add(summary);

  @override
  Future<void> remove(String matchId) async {}

  @override
  Future<List<MatchSummary>> load() async => recorded;
}

class _TestController extends GameController {
  void force(GameState next) => state = next;
}

ProviderContainer _container(_FakeStore store) {
  final c = ProviderContainer(overrides: [matchHistoryStoreProvider.overrideWithValue(store)]);
  addTearDown(c.dispose);
  return c;
}

Widget _screen(_FakeStore store, {GameParams params = const GameParams(), GameController? controller}) => ProviderScope(
  overrides: [
    matchHistoryStoreProvider.overrideWithValue(store),
    if (controller != null) gameControllerProvider.overrideWith(() => controller),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: GameScreen(params: params),
  ),
);

BoardState _boardWith(int owned, {BoardStatus status = BoardStatus.active}) => BoardState.initial().copyWith(
  status: status,
  cells: [
    for (var j = 0; j < 9; j++) BoardState.initial().cells[j].copyWith(owner: j < owned ? Player.playerOne : null),
  ],
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('GameController.timeOut', () {
    test('the player to move loses', () {
      final c = _container(_FakeStore());
      final ctrl = c.read(gameControllerProvider.notifier)..startGame(timeControl: TimeControl.speed);
      ctrl.timeOut();
      expect(c.read(gameControllerProvider).result, GameResult.wonByPlayerTwo);
      expect(ctrl.timedOut, isTrue);
    });

    test('bot game: recorded once as a loss, and undo cannot revive it', () async {
      final store = _FakeStore();
      final c = _container(store);
      final ctrl = c.read(gameControllerProvider.notifier)
        ..startGame(timeControl: TimeControl.speed, bot: BotDifficulty.easy);
      ctrl.timeOut();
      ctrl.timeOut();
      await Future<void>.delayed(Duration.zero);
      expect(store.recorded, hasLength(1));
      expect(store.recorded.single.outcome, MatchOutcome.loss);
      ctrl.undoMove();
      expect(c.read(gameControllerProvider).result, GameResult.wonByPlayerTwo);
      expect(ctrl.canUndo, isFalse);
    });

    test('a game started outside Stats, like practice, is not recorded', () async {
      final store = _FakeStore();
      final c = _container(store);
      c.read(gameControllerProvider.notifier)
        ..startGame(bot: BotDifficulty.easy, countsInStats: false)
        ..timeOut();
      await Future<void>.delayed(Duration.zero);
      expect(store.recorded, isEmpty);
    });

    test('is a no-op once the game is finished', () {
      final c = _container(_FakeStore());
      final ctrl = c.read(gameControllerProvider.notifier)..startGame(timeControl: TimeControl.speed);
      ctrl.timeOut();
      ctrl.timeOut();
      expect(c.read(gameControllerProvider).result, GameResult.wonByPlayerTwo);
    });
  });

  group('game screen', () {
    testWidgets('a Speed game ends by timeout after 15 seconds', (tester) async {
      final store = _FakeStore();
      await tester.pumpWidget(_screen(store, params: const GameParams(timeControl: TimeControl.speed)));
      final container = ProviderScope.containerOf(tester.element(find.byType(GameScreen)));
      container.read(gameControllerProvider.notifier).startGame(timeControl: TimeControl.speed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 16));
      expect(container.read(gameControllerProvider).result, GameResult.wonByPlayerTwo);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text("Time's up: Player 2 wins"), findsOneWidget);
      // Header shows the final move count (0), not "Turn 1".
      expect(find.text('Turn 0'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('turn label equals moves played after the game ends', (tester) async {
      final ctrl = _TestController();
      await tester.pumpWidget(_screen(_FakeStore(), controller: ctrl));
      final moved = GameState.initial().copyWith(
        boards: [_boardWith(3), for (var i = 1; i < 9; i++) BoardState.initial()],
      );
      ctrl.force(moved);
      await tester.pump();
      expect(find.text('Turn 4'), findsOneWidget);
      ctrl.force(moved.copyWith(result: GameResult.wonByPlayerOne));
      await tester.pump();
      expect(find.text('Turn 3'), findsOneWidget);
    });

    testWidgets('free-move hint: hidden on move 1, shown when unconstrained or sent to a closed board', (tester) async {
      final ctrl = _TestController();
      await tester.pumpWidget(_screen(_FakeStore(), controller: ctrl));
      const hint = 'Free move: play in any open board';
      expect(find.text(hint), findsNothing);

      GameState after({int? next, BoardStatus closed = BoardStatus.active}) => GameState.initial().copyWith(
        boards: [
          _boardWith(1),
          for (var i = 1; i < 9; i++) BoardState.initial().copyWith(status: i == 4 ? closed : BoardStatus.active),
        ],
        nextBoardIndex: next,
      );

      ctrl.force(GameState.initial());
      await tester.pump();
      expect(find.text(hint), findsNothing);
      ctrl.force(after(next: 1));
      await tester.pump();
      expect(find.text(hint), findsNothing);
      ctrl.force(after());
      await tester.pump();
      expect(find.text(hint), findsOneWidget);
      ctrl.force(after(next: 4, closed: BoardStatus.wonByPlayerTwo));
      await tester.pump();
      expect(find.text(hint), findsOneWidget);
      ctrl.force(after(next: 4));
      await tester.pump();
      expect(find.text(hint), findsNothing);
      await tester.pump(const Duration(seconds: 1)); // let board animations flush their timers
    });
  });
}
