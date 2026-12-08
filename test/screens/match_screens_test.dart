import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _Controller extends GameController {
  void force(GameState next) => state = next;
}

BoardState _board(String cells, BoardStatus status) => BoardState(
  cells: [
    for (final c in cells.split(''))
      CellState(owner: c == 'X' ? Player.playerOne : (c == 'O' ? Player.playerTwo : null)),
  ],
  status: status,
);

const _x = BoardStatus.wonByPlayerOne;
const _o = BoardStatus.wonByPlayerTwo;
const _open = BoardStatus.active;

/// Free move: board 8 is full-ish and closed, so the mover may pick any open board.
GameState _midGame() => GameState.initial().copyWith(
  boards: [
    _board('XXXOO..O.', _x),
    _board('X.OO.X...', _open),
    _board('O.X.O....', _open),
    _board('..X.O..X.', _open),
    _board('OXXXOO..O', _o),
    _board('X........', _open),
    _board('.O.......', _open),
    _board('..X..O...', _open),
    _board('XOXXOOOXX', BoardStatus.tied),
  ],
  nextBoardIndex: 8,
  currentPlayer: Player.playerOne,
);

GameState _finished(GameResult result, List<BoardStatus> statuses) => GameState.initial().copyWith(
  result: result,
  boards: [
    for (final s in statuses)
      _board(s == _x ? 'XXXOO.O..' : (s == _o ? 'OOOXX.X..' : 'XO.....O.'), s),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  GameState game, {
  GameParams params = const GameParams(vsBot: true, difficulty: BotDifficulty.hard),
  String boardTheme = 'board.default_dark',
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'loadout.boardTheme': boardTheme});
  final prefs = await SharedPreferences.getInstance();
  final controller = _Controller();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        gameControllerProvider.overrideWith(() => controller),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(key: const ValueKey('shot'), child: GameScreen(params: params)),
      ),
    ),
  );
  controller.force(game);
  await tester.pump();
  // Past the win-line hold, then let the result's entrance animation finish.
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _shoot(WidgetTester tester, String name) => tester.runAsync(() async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  File('build/screens/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes.buffer.asUint8List());
});

final _win = _finished(GameResult.wonByPlayerOne, [_x, _x, _x, _o, _open, _o, _open, _open, _open]);
final _loss = _finished(GameResult.wonByPlayerTwo, [_o, _o, _o, _x, _open, _open, _open, _open, _open]);
final _draw = _finished(GameResult.tied, [_x, _o, _x, _o, _x, _o, _o, _x, BoardStatus.tied]);

Future<void> _loadBundledFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest) {
    final loader = FontLoader((entry as Map<String, dynamic>)['family'] as String);
    for (final font in entry['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load((font as Map<String, dynamic>)['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadBundledFonts);

  test('the results background never matches a mascot body colour', () {
    for (final c in cosmeticsIn(CosmeticCategory.character)) {
      expect(characterBodyColor(c.id), isNot(MatchResultView.background), reason: c.id);
    }
  });

  group('no overflow at 320x568 and 1.3x text', () {
    final cases = {
      'match': _midGame(),
      'win': _win,
      'loss': _loss,
      'draw': _draw,
    };
    for (final MapEntry(key: name, value: game) in cases.entries) {
      testWidgets(name, (tester) async {
        await _pump(tester, game, size: const Size(320, 568), scale: 1.3);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('screenshots', () {
    testWidgets('match', (tester) async {
      await _pump(tester, _midGame());
      expect(find.text('Free move: play in any open board'), findsOneWidget);
      await _shoot(tester, 'match_dark');
    });
    testWidgets('match on Arctic White', (tester) async {
      await _pump(tester, _midGame(), boardTheme: 'board.arctic_white');
      await _shoot(tester, 'match_arctic');
    });
    testWidgets('match at 320', (tester) async {
      await _pump(tester, _midGame(), size: const Size(320, 568));
      await _shoot(tester, 'match_320');
    });
    testWidgets('win', (tester) async {
      await _pump(tester, _win);
      await _shoot(tester, 'result_win');
    });
    testWidgets('loss', (tester) async {
      await _pump(tester, _loss);
      await _shoot(tester, 'result_loss');
    });
    testWidgets('draw', (tester) async {
      await _pump(tester, _draw);
      await _shoot(tester, 'result_draw');
    });
    testWidgets('win at 320', (tester) async {
      await _pump(tester, _win, size: const Size(320, 568));
      await _shoot(tester, 'result_win_320');
    });
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
