import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/widgets/cell.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/l10n/l10n.dart';

late SharedPreferences _prefs;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });
  testWidgets('only legal empty cells forward the selected move', (tester) async {
    final game = GameRepository().makeMove(GameState.initial(), 0, 0);
    final moves = <(int, int)>[];

    await tester.pumpWidget(_board(game, onMove: (board, cell) => moves.add((board, cell))));
    await tester.tap(find.byKey(const ValueKey('b0c0')));
    await tester.tap(find.byKey(const ValueKey('b1c1')));
    await tester.tap(find.byKey(const ValueKey('b0c1')));

    expect(moves, [(0, 1)]);
  });

  testWidgets('a closed destination leaves other boards playable', (tester) async {
    final initial = GameState.initial();
    final boards = [...initial.boards];
    boards[0] = boards[0].copyWith(status: BoardStatus.tied);
    final moves = <(int, int)>[];

    await tester.pumpWidget(
      _board(initial.copyWith(boards: boards, nextBoardIndex: 0), onMove: (board, cell) => moves.add((board, cell))),
    );
    await tester.tap(find.byKey(const ValueKey('b0c0')), warnIfMissed: false);
    await tester.tap(find.byKey(const ValueKey('b1c1')));

    expect(moves, [(1, 1)]);
  });

  testWidgets('a read-only board still shows the confirmed move', (tester) async {
    final game = GameRepository().makeMove(GameState.initial(), 0, 0);

    await tester.pumpWidget(_board(game, lastMove: (boardIdx: 0, cellIdx: 0)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('b0c1')));

    final markedCell = find.byKey(const ValueKey('b0c0'));
    expect(tester.widget<CellWidget>(markedCell).isLast, isTrue);
    final markBackground = tester.widget<Container>(find.descendant(of: markedCell, matching: find.byType(Container)));
    expect((markBackground.decoration as BoxDecoration).color?.a, greaterThan(0));
    expect(
      tester
          .widget<GestureDetector>(
            find.descendant(of: find.byKey(const ValueKey('b0c1')), matching: find.byType(GestureDetector)),
          )
          .onTap,
      isNull,
    );
  });

  test('local undo restores the previous confirmed move and position', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(gameControllerProvider, (_, _) {});
    addTearDown(subscription.close);
    final controller = container.read(gameControllerProvider.notifier);

    controller.makeMove(0, 4);
    controller.makeMove(4, 2);
    expect(controller.lastMove, (boardIdx: 4, cellIdx: 2));

    controller.undoMove();
    expect(controller.lastMove, (boardIdx: 0, cellIdx: 4));
    expect(container.read(gameControllerProvider).nextBoardIndex, 4);

    controller.resetGame();
    expect(controller.lastMove, isNull);
  });
}

Widget _board(GameState game, {({int boardIdx, int cellIdx})? lastMove, void Function(int board, int cell)? onMove}) =>
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(_prefs)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Center(
          child: SizedBox.square(
            dimension: 300,
            child: MetaBoardWidget(game: game, lastMove: lastMove, onMove: onMove),
          ),
        ),
      ),
    );
