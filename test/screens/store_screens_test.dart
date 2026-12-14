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
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/features/setup/presentation/screens/setup_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

import '../features/rooms/fake_room_client.dart';
import '../fixtures/seeded_history.dart';

/// Raw material for the App Store and Play screenshots: real screens at store resolution, plus the board and the
/// mascots on transparent backgrounds. The compositions live outside the app; this only renders the app's pixels.
///
/// SCREENS=1 flutter test test/screens/store_screens_test.dart   → build/store/{phone,tablet,art}/*.png

class _Device {
  const _Device(this.name, this.size, this.top, this.bottom, this.ratio);
  final String name;
  final Size size; // logical
  final double top, bottom; // safe area, logical
  final double ratio; // output pixels per logical pixel
}

// iPhone 6.9" (1290×2796) and iPad 13" (2064×2752).
const _phone = _Device('phone', Size(430, 932), 59, 34, 3);
const _tablet = _Device('tablet', Size(1032, 1376), 24, 20, 2);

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

/// A tense middle game: X holds two corners, O holds the centre, play is sent to the top-right board.
GameState _midGame() => GameState.initial().copyWith(
  boards: [
    _board('XXXOO..O.', _x),
    _board('X.OO.X..O', _open),
    _board('O.X.X..O.', _open),
    _board('..X.O..XO', _open),
    _board('OXXOOOX.O', _o),
    _board('X..O.X...', _open),
    _board('.O..X..O.', _open),
    _board('O.X..O.X.', _open),
    _board('XOXOXOO.X', _x),
  ],
  nextBoardIndex: 2,
  currentPlayer: Player.playerOne,
);

GameState _won() => GameState.initial().copyWith(
  result: GameResult.wonByPlayerOne,
  boards: [
    _board('XXXOO..O.', _x),
    _board('O.XOXO.X.', _open),
    _board('OOOXX.X..', _o),
    _board('XO.XO.X..', _x),
    _board('OXXOOOX.O', _o),
    _board('X..O.X...', _open),
    _board('X..XO.XO.', _x),
    _board('O.X..O.X.', _open),
    _board('XOXOXOO.X', _x),
  ],
);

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

Future<void> _pump(
  WidgetTester tester,
  _Device device,
  Widget child, {
  NavTab? tab,
  GameState? game,
  Map<String, Object?>? room,
  Map<String, Object> prefs = const {},
  bool transparent = false,
}) async {
  tester.view.devicePixelRatio = device.ratio;
  tester.view.physicalSize = device.size * device.ratio;
  final padding = FakeViewPadding(top: device.top * device.ratio, bottom: device.bottom * device.ratio);
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({MatchHistoryStore.key: seededHistory(13), ...prefs});
  final store = await SharedPreferences.getInstance();
  final controller = _Controller();
  final client = FakeRoomClient()..previewSeconds = 30;
  addTearDown(client.close);
  final content = tab == null
      ? child
      : Column(
          children: [
            Expanded(
              child: Builder(
                builder: (context) => MediaQuery.removePadding(context: context, removeBottom: true, child: child),
              ),
            ),
            BottomNavWidget(active: tab),
          ],
        );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(store),
        gameControllerProvider.overrideWith(() => controller),
        roomClientProvider.overrideWith((ref) async => client),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: transparent
            ? Center(
                child: RepaintBoundary(key: const ValueKey('shot'), child: content),
              )
            : Material(
                color: AppTheme.canvas,
                child: RepaintBoundary(
                  key: const ValueKey('shot'),
                  child: ColoredBox(color: AppTheme.canvas, child: content),
                ),
              ),
      ),
    ),
  );
  if (game != null) controller.force(game);
  await tester.pump();
  await tester.pump();
  if (room != null) client.emit(room);
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<void> _shoot(WidgetTester tester, String path, double ratio) async {
  expect(tester.takeException(), isNull);
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('build/store/$path.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes.buffer.asUint8List());
  });
  // flutter_animate leaves zero-length timers behind; unmount and flush them.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).first);
  await tester.pump();
  await tester.tap(find.text(label).first);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  setUpAll(_loadBundledFonts);

  const bot = GameParams(vsBot: true, difficulty: BotDifficulty.hard);
  const moves =
      'XXXOO..O.X.OO.X...O.X.O......X.O..X.'
      'OXXXOO..OX.........O.........X..O....';
  const boards = ['X', 'open', 'open', 'open', 'O', 'open', 'open', 'open', 'open'];

  group('store', () {
    for (final d in [_phone, _tablet]) {
      final dir = d.name;
      testWidgets('$dir home', (t) async {
        await _pump(t, d, const HomeScreen(), tab: NavTab.home);
        await _shoot(t, '$dir/home', d.ratio);
      });
      testWidgets('$dir match', (t) async {
        await _pump(t, d, const GameScreen(params: bot), game: _midGame());
        await _shoot(t, '$dir/match', d.ratio);
      });
      testWidgets('$dir match obsidian', (t) async {
        await _pump(
          t,
          d,
          const GameScreen(params: bot),
          game: _midGame(),
          prefs: {'loadout.boardTheme': 'board.obsidian_gold'},
        );
        await _shoot(t, '$dir/match_obsidian', d.ratio);
      });
      testWidgets('$dir win', (t) async {
        await _pump(t, d, const GameScreen(params: bot), game: _won());
        await _shoot(t, '$dir/win', d.ratio);
      });
      testWidgets('$dir setup bot', (t) async {
        await _pump(t, d, const SetupScreen(params: SetupParams(mode: GameMode.classic, vsBot: true)));
        await _shoot(t, '$dir/setup_bot', d.ratio);
      });
      testWidgets('$dir stats', (t) async {
        await _pump(t, d, const StatsScreen(), tab: NavTab.stats);
        await _shoot(t, '$dir/stats', d.ratio);
      });
      for (final (label, name) in [('Characters', 'characters'), ('Boards', 'boards'), ('Symbols', 'symbols')]) {
        testWidgets('$dir locker $name', (t) async {
          await _pump(t, d, const LockerScreen(), tab: NavTab.locker);
          await _tap(t, label);
          await _shoot(t, '$dir/locker_$name', d.ratio);
        });
      }
      testWidgets('$dir online lobby', (t) async {
        await _pump(t, d, const RoomScreen(roomId: 'room'), room: wireRoom(guest: null));
        await _shoot(t, '$dir/online_lobby', d.ratio);
      });
      testWidgets('$dir online match', (t) async {
        await _pump(
          t,
          d,
          const RoomScreen(roomId: 'room'),
          room: wireRoom(
            phase: 'playing',
            match: wireMatch(moves: moves, boards: boards),
          ),
        );
        await _shoot(t, '$dir/online_match', d.ratio);
      });
    }

    for (final (name, game) in [('board_mid', _midGame()), ('board_won', _won())]) {
      testWidgets('art $name', (t) async {
        await _pump(t, _tablet, SizedBox.square(dimension: 900, child: MetaBoardWidget(game: game)), transparent: true);
        await _shoot(t, 'art/$name', 3);
      });
    }
    for (final id in ['character.exo', 'character.ola', 'character.bloo']) {
      for (final state in [CharacterState.idle, CharacterState.happy, CharacterState.victory]) {
        // Bloo plays as X but keeps its own colour, the way the Locker shows it.
        final side = id == 'character.ola' ? Player.playerTwo : Player.playerOne;
        final body = id == 'character.bloo' ? AppTheme.periwinkle : null;
        testWidgets('art $id ${state.name}', (t) async {
          await _pump(
            t,
            _tablet,
            Padding(
              padding: const EdgeInsets.all(40),
              child: CharacterView(
                characterId: id,
                state: state,
                size: 360,
                side: side,
                bodyColor: body,
                animate: false,
              ),
            ),
            transparent: true,
          );
          await _shoot(t, 'art/${id.split('.').last}_${state.name}', 3);
        });
      }
    }
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/store/*.png' : false);
}
