import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/domain/win_line.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/l10n/l10n.dart';

const _lines = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], //
  [0, 3, 6], [1, 4, 7], [2, 5, 8], //
  [0, 4, 8], [2, 4, 6],
];

BoardState _cells(Iterable<int> owned, {BoardStatus status = BoardStatus.active}) => BoardState(
  cells: [for (var i = 0; i < 9; i++) CellState(owner: owned.contains(i) ? Player.playerOne : null)],
  status: status,
);

GameState _game(Iterable<int> won, {GameResult result = GameResult.inProgress}) => GameState.initial().copyWith(
  boards: [
    for (var i = 0; i < 9; i++) _cells([], status: won.contains(i) ? BoardStatus.wonByPlayerOne : BoardStatus.active),
  ],
  result: result,
);

class _TestController extends GameController {
  void force(GameState next) => state = next;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('win line helpers', () {
    test('finds every small board line', () {
      for (final line in _lines) {
        expect(smallBoardWinLine(_cells(line, status: BoardStatus.wonByPlayerOne)), line);
      }
    });

    test('finds every macro line', () {
      for (final line in _lines) {
        expect(macroWinLine(_game(line, result: GameResult.wonByPlayerOne)), line);
      }
    });

    test('returns null without a line', () {
      expect(smallBoardWinLine(_cells([0, 1, 3])), isNull);
      expect(macroWinLine(_game([0, 1, 3])), isNull);
      expect(macroWinLine(GameState.initial()), isNull);
    });
  });

  group('macro line', () {
    testWidgets('draws only when the result flips to a win', (tester) async {
      await tester.pumpWidget(_host(_game([0, 1])));
      expect(find.byType(WinLine), findsNothing);

      await tester.pumpWidget(_host(_game([0, 1, 2], result: GameResult.wonByPlayerOne)));
      expect(find.byType(WinLine), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('a finished game shown first stays static', (tester) async {
      await tester.pumpWidget(_host(_game([0, 1, 2], result: GameResult.wonByPlayerOne)));
      await tester.pumpAndSettle();
      expect(find.byType(WinLine), findsNothing);
    });

    testWidgets('a rematch clears the line and a draw never draws one', (tester) async {
      await tester.pumpWidget(_host(_game([0, 1])));
      await tester.pumpWidget(_host(_game([0, 1, 2], result: GameResult.wonByPlayerOne)));
      await tester.pumpWidget(_host(GameState.initial()));
      expect(find.byType(WinLine), findsNothing);

      await tester.pumpWidget(_host(_game([0, 1], result: GameResult.tied)));
      expect(find.byType(WinLine), findsNothing);
      await tester.pumpAndSettle();
    });
  });

  group('small board line', () {
    GameState withBoard0(BoardState board) =>
        GameState.initial().copyWith(boards: [board, ...GameState.initial().boards.skip(1)]);

    testWidgets('draws on capture but not for a board that arrives won', (tester) async {
      final won = _cells([0, 1, 2], status: BoardStatus.wonByPlayerOne);
      await tester.pumpWidget(_host(withBoard0(_cells([0, 1]))));
      await tester.pumpWidget(_host(withBoard0(won)));
      expect(find.byType(WinLine), findsOneWidget);
      await tester.pumpAndSettle();

      await tester.pumpWidget(_host(withBoard0(won), key: const ValueKey('fresh')));
      await tester.pumpAndSettle();
      expect(find.byType(WinLine), findsNothing);
    });
  });

  group('local result overlay', () {
    testWidgets('appears only after the line hold', (tester) async {
      final controller = _TestController();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [gameControllerProvider.overrideWith(() => controller)],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: GameScreen(params: GameParams()),
          ),
        ),
      );
      controller.force(_game([0, 1, 2], result: GameResult.wonByPlayerOne));
      await tester.pump();
      expect(find.byType(WinLine), findsOneWidget);

      await tester.pump(winLineHold - const Duration(milliseconds: 50));
      expect(find.text('Play Again'), findsNothing);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Play Again'), findsOneWidget);
    });
  });
}

Widget _host(GameState game, {Key? key}) => ProviderScope(
  key: key,
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Center(
      child: SizedBox.square(dimension: 300, child: MetaBoardWidget(game: game)),
    ),
  ),
);
