import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/placement_effect.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Pictures of the cosmetics added with the Supporter Pack work, written to build/screens/cosmetic_*.png. Run with
/// SCREENS=1. The art is judged by eye, so nothing is asserted beyond "it draws".

class _OwnsEverything implements EntitlementService {
  @override
  bool owns(String id) => true;
}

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

GameState _won() => GameState.initial().copyWith(
  result: GameResult.wonByPlayerOne,
  boards: [
    for (final s in [_x, _x, _x, _o, _open, _o, _open, _open, _open])
      _board(s == _x ? 'XXXOO.O..' : (s == _o ? 'OOOXX.X..' : 'XO.....O.'), s),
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

const _shot = ValueKey('shot');

Widget _app(Widget home, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: [entitlementsProvider.overrideWithValue(_OwnsEverything()), ...overrides],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RepaintBoundary(key: _shot, child: home),
    ),
  );
}

Future<SharedPreferences> _prefs(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void _phone(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
}

Future<ui.Image> _capture(WidgetTester tester) async {
  late ui.Image image;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shot));
    image = await boundary.toImage(pixelRatio: 2);
  });
  return image;
}

Future<void> _write(WidgetTester tester, String name, ui.Image image) => tester.runAsync(() async {
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  File('build/screens/cosmetic_$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes.buffer.asUint8List());
});

Future<void> _shoot(WidgetTester tester, String name) async => _write(tester, name, await _capture(tester));

/// Steps real 16 ms frames up to [until]: one big pump would freeze animations that start from a timer.
Future<void> _advance(WidgetTester tester, Duration from, Duration until) async {
  for (var t = from; t < until; t += const Duration(milliseconds: 16)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// One picture with a frame of [widget] at each of [times], side by side.
Future<void> _frames(WidgetTester tester, String name, Widget widget, List<int> times, Size size) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  addTearDown(tester.view.reset);
  final images = <ui.Image>[];
  for (final t in times) {
    await tester.pumpWidget(_app(widget));
    await tester.pump();
    await _advance(tester, Duration.zero, Duration(milliseconds: t));
    images.add(await _capture(tester));
    await tester.pumpWidget(const SizedBox());
  }
  late ui.Image sheet;
  await tester.runAsync(() async {
    final w = images.fold<int>(0, (sum, i) => sum + i.width);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    var x = 0.0;
    for (final i in images) {
      canvas.drawImage(i, Offset(x, 0), Paint());
      x += i.width;
    }
    sheet = await recorder.endRecording().toImage(w, images.first.height);
  });
  await _write(tester, name, sheet);
}

String _slug(String id) => id.replaceAll('.', '_');

final _newIds = [
  CosmeticIds.characterZig,
  CosmeticIds.characterPuff,
  CosmeticIds.characterCrown,
  CosmeticIds.boardSunset,
  CosmeticIds.boardOceanDeep,
  CosmeticIds.boardCandyPop,
  CosmeticIds.boardLava,
  CosmeticIds.boardAurora,
  CosmeticIds.boardSynthwave,
  CosmeticIds.symbolBrush,
  CosmeticIds.symbolGilded,
  CosmeticIds.placeSplash,
  CosmeticIds.placeSparkle,
  CosmeticIds.victoryFireworks,
];

void main() {
  setUpAll(_loadBundledFonts);

  group('screenshots', () {
    // Locker art, exactly as the grid draws it, big, with the item's name under it.
    for (final id in _newIds) {
      testWidgets('locker art $id', (tester) async {
        _phone(tester, const Size(240, 260));
        final prefs = await _prefs({});
        await tester.pumpWidget(
          _app(
            Builder(
              builder: (context) => ColoredBox(
                color: AppTheme.canvas,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LockerItemArt(item: cosmeticById(id)!, size: 180),
                      const SizedBox(height: 12),
                      Text(
                        cosmeticById(id)!.name(context.l10n),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          ),
        );
        await tester.pump();
        await _advance(tester, Duration.zero, const Duration(milliseconds: 500));
        await _shoot(tester, id);
      });
    }

    // A real match in each new theme, mid-game.
    for (final id in [
      CosmeticIds.boardSunset,
      CosmeticIds.boardOceanDeep,
      CosmeticIds.boardCandyPop,
      CosmeticIds.boardLava,
      CosmeticIds.boardAurora,
      CosmeticIds.boardSynthwave,
    ]) {
      testWidgets('match on $id', (tester) async {
        _phone(tester, const Size(390, 844));
        final prefs = await _prefs({'loadout.boardTheme': id});
        final controller = _Controller();
        await tester.pumpWidget(
          _app(
            const GameScreen(params: GameParams(vsBot: true, difficulty: BotDifficulty.hard)),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              gameControllerProvider.overrideWith(() => controller),
            ],
          ),
        );
        controller.force(_midGame());
        await tester.pump();
        await _advance(tester, Duration.zero, const Duration(seconds: 2));
        await _shoot(tester, 'match_${_slug(id)}');
      });
    }

    // Each new mascot in four states, in its own colour and as each side of a match.
    for (final id in [CosmeticIds.characterZig, CosmeticIds.characterPuff, CosmeticIds.characterCrown]) {
      testWidgets('mascot $id', (tester) async {
        _phone(tester, const Size(720, 560));
        final prefs = await _prefs({});
        Widget row({Player? side}) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final state in [
              CharacterState.idle,
              CharacterState.happy,
              CharacterState.victory,
              CharacterState.defeat,
            ])
              CharacterView(characterId: id, state: state, side: side, size: 150, animate: false),
          ],
        );
        await tester.pumpWidget(
          _app(
            ColoredBox(
              color: AppTheme.canvas,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  row(),
                  row(side: Player.playerOne),
                  row(side: Player.playerTwo),
                ],
              ),
            ),
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          ),
        );
        await tester.pump();
        await _shoot(tester, '${_slug(id)}_states');
      });
    }

    // Both new symbol styles on a dark, a light and the two new dramatic boards, both letters, two sizes.
    for (final id in [CosmeticIds.symbolBrush, CosmeticIds.symbolGilded]) {
      testWidgets('marks $id', (tester) async {
        _phone(tester, const Size(780, 460));
        final prefs = await _prefs({});
        final themes = [
          'board.default_dark',
          'board.arctic_white',
          CosmeticIds.boardCandyPop,
          CosmeticIds.boardLava,
          CosmeticIds.boardAurora,
          CosmeticIds.boardSynthwave,
        ];
        Widget tile(String theme) {
          final t = boardThemeById(theme);
          return Container(
            color: t.preview,
            width: 250,
            height: 210,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                SymbolView(player: Player.playerOne, styleId: id, size: 70, color: t.you),
                SymbolView(player: Player.playerTwo, styleId: id, size: 70, color: t.them),
                SymbolView(player: Player.playerOne, styleId: id, size: 30, color: t.you, strokeWidth: 30 * 0.22),
                SymbolView(player: Player.playerTwo, styleId: id, size: 30, color: t.them, strokeWidth: 30 * 0.22),
              ],
            ),
          );
        }

        // The style paints its outline in the equipped board's colour, so each tile gets its own scope.
        await tester.pumpWidget(
          _app(
            ColoredBox(
              color: AppTheme.canvas,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final theme in themes)
                    ProviderScope(
                      overrides: [equippedBoardThemeProvider.overrideWithValue(boardThemeById(theme))],
                      child: tile(theme),
                    ),
                ],
              ),
            ),
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          ),
        );
        await tester.pump();
        await _shoot(tester, '${_slug(id)}_marks');
      });
    }

    // Frames of the placement effects: the mark landing in a cell, 6 moments.
    for (final id in [CosmeticIds.placeSplash, CosmeticIds.placeSparkle]) {
      testWidgets('frames $id', (tester) async {
        final prefs = await _prefs({});
        final theme = boardThemeById('board.default_dark');
        await _frames(
          tester,
          '${_slug(id)}_frames',
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: ColoredBox(
              color: theme.preview,
              child: Center(
                child: SizedBox.square(
                  dimension: 150,
                  child: PlacementEffect(
                    placementId: id,
                    size: 150,
                    color: theme.you,
                    child: SymbolView(player: Player.playerOne, size: 82, color: theme.you, strokeWidth: 18),
                  ),
                ),
              ),
            ),
          ),
          const [40, 120, 220, 340, 480, 640],
          const Size(260, 260),
        );
      });
    }

    testWidgets('frames victory.fireworks', (tester) async {
      await _frames(
        tester,
        'victory_fireworks_frames',
        const ColoredBox(
          color: AppTheme.canvas,
          child: VictoryCelebration(celebrationId: CosmeticIds.victoryFireworks),
        ),
        const [600, 1200, 1800, 2500, 3100],
        const Size(220, 480),
      );
    });

    testWidgets('result screen with fireworks', (tester) async {
      _phone(tester, const Size(390, 844));
      final prefs = await _prefs({'loadout.victoryCelebration': CosmeticIds.victoryFireworks});
      final controller = _Controller();
      await tester.pumpWidget(
        _app(
          const GameScreen(params: GameParams(vsBot: true, difficulty: BotDifficulty.hard)),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            gameControllerProvider.overrideWith(() => controller),
          ],
        ),
      );
      controller.force(_won());
      await tester.pump();
      await _advance(tester, Duration.zero, const Duration(milliseconds: 4800));
      for (final name in ['a', 'b', 'c']) {
        await _advance(tester, Duration.zero, const Duration(milliseconds: 700));
        await _shoot(tester, 'result_fireworks_$name');
      }
    });

    // The Locker: the Effects tab (placements and celebrations) and a Purchase-locked legendary item.
    testWidgets('locker legendary item', (tester) async {
      _phone(tester, const Size(390, 844));
      final prefs = await _prefs({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RepaintBoundary(
              key: _shot,
              child: LockerItemScreen(itemId: CosmeticIds.characterCrown),
            ),
          ),
        ),
      );
      await tester.pump();
      await _advance(tester, Duration.zero, const Duration(seconds: 1));
      await _shoot(tester, 'locker_item_crown');
    });

    testWidgets('locker effects tab', (tester) async {
      _phone(tester, const Size(390, 1100));
      final prefs = await _prefs({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const RepaintBoundary(key: _shot, child: LockerScreen()),
          ),
        ),
      );
      await tester.pump();
      await tester.ensureVisible(find.text('Effects'));
      await tester.tap(find.text('Effects'));
      await tester.pump();
      await _advance(tester, Duration.zero, const Duration(seconds: 1));
      await _shoot(tester, 'locker_effects');
    });
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/cosmetic_*.png' : false);
}
