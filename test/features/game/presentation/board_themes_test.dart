import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// X = 1, O = 2, anything else empty; 9 chars row-major.
BoardState _board(String cells, BoardStatus status) => BoardState(
  cells: [
    for (final c in cells.split(''))
      CellState(owner: c == 'X' ? Player.playerOne : (c == 'O' ? Player.playerTwo : null)),
  ],
  status: status,
);

/// Mid-game: X won board 0, O won board 4, board 8 tied, board 2 is the only legal board, last move at b1 c2.
GameState _midGame() {
  final boards = [
    _board('XXXOO..O.', BoardStatus.wonByPlayerOne),
    _board('X.OO.X...', BoardStatus.active),
    _board('O.X.O....', BoardStatus.active),
    _board('..X.O..X.', BoardStatus.active),
    _board('OXXXOO..O', BoardStatus.wonByPlayerTwo),
    _board('X........', BoardStatus.active),
    _board('.O.......', BoardStatus.active),
    _board('..X..O...', BoardStatus.active),
    _board('XOXXOOOXX', BoardStatus.tied),
  ];
  return GameState.initial().copyWith(boards: boards, nextBoardIndex: 2, currentPlayer: Player.playerOne);
}

void main() {
  testWidgets('every theme renders a mid-game board', skip: Platform.environment['BOARDS'] != '1', (tester) async {
    tester.view.physicalSize = const Size(390, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final theme in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>()) {
      SharedPreferences.setMockInitialValues({'loadout.boardTheme': theme.id});
      final prefs = await SharedPreferences.getInstance();
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(theme.id),
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: RepaintBoundary(
              key: key,
              child: Container(
                color: AppTheme.bg,
                padding: const EdgeInsets.all(16),
                child: MetaBoardWidget(game: _midGame(), lastMove: (boardIdx: 1, cellIdx: 2)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/boards/${theme.id.split('.').last}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });

  testWidgets('a won small board is covered by an opaque tile, so cell marks do not show through', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Center(
            child: SmallBoardWidget(
              board: _board('XXXOO..O.', BoardStatus.wonByPlayerOne),
              boardIndex: 0,
              isActive: false,
              boardSize: 120,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final theme = boardThemeById('board.default_dark');
    final fill = wonTileFill(theme.preview, theme.you);
    expect(fill.a, 1.0);
    final tiles = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.decoration is BoxDecoration && (c.decoration! as BoxDecoration).color == fill);
    expect(tiles, hasLength(1));
  });
}
