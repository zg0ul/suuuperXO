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
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/widgets/reset_rush_rules_card.dart';
import 'package:suuuperxo/features/game/presentation/widgets/variant_preview.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _Controller extends GameController {
  void force(GameState next) => state = next;
}

BoardState _board(String cells, [BoardStatus status = BoardStatus.active]) => BoardState(
  cells: [
    for (final c in cells.split(''))
      CellState(owner: c == 'X' ? Player.playerOne : (c == 'O' ? Player.playerTwo : null)),
  ],
  status: status,
);

/// A busy Reset Rush board one move before X captures the centre (4, 6), with O holding the bottom right board.
final _beforeWipe = GameState.initial(variant: GameVariant.resetRush).copyWith(
  boards: [
    _board('O.X.O....'),
    _board('...X..O..'),
    _board('.O..O....'),
    _board('......O..'),
    _board('O.X.X..O.'),
    _board('X..O.....'),
    _board('....X..X.'),
    _board('X.O......'),
    _board('OOOXX.X..', BoardStatus.wonByPlayerTwo),
  ],
  currentPlayer: Player.playerOne,
  nextBoardIndex: 4,
  moveCount: 18,
);

Future<void> _setView(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
}

Widget _app(SharedPreferences prefs, Widget home, {GameController? controller, double scale = 1}) => ProviderScope(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    if (controller != null) gameControllerProvider.overrideWith(() => controller),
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
    home: RepaintBoundary(key: const ValueKey('shot'), child: home),
  ),
);

/// The game screen [after] the capture by [ms] milliseconds.
Future<void> _midWipe(WidgetTester tester, int ms, {bool rulesSeen = true}) async {
  await _setView(tester, const Size(390, 844));
  SharedPreferences.setMockInitialValues({resetRushRulesSeenKey: rulesSeen});
  final prefs = await SharedPreferences.getInstance();
  final controller = _Controller();
  await tester.pumpWidget(
    _app(
      prefs,
      const GameScreen(
        params: GameParams(variant: GameVariant.resetRush, vsBot: true, difficulty: BotDifficulty.hard),
      ),
      controller: controller,
    ),
  );
  controller.force(_beforeWipe);
  await _frames(tester, 1500);
  controller.force(GameRepository().makeMove(_beforeWipe, 4, 6));
  await _frames(tester, ms);
}

/// Real frames, so animations that start from a timer (the small board's overlay) move as on a phone.
Future<void> _frames(WidgetTester tester, int ms) async {
  await tester.pump();
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(Duration(milliseconds: ms - t < 16 ? ms - t : 16));
  }
}

Future<void> _shoot(WidgetTester tester, String name) => tester.runAsync(() async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  File('build/screens/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes.buffer.asUint8List());
});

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

  testWidgets('the rules fit at 320x568 with 1.3x text', (tester) async {
    await _setView(tester, const Size(320, 568));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      _app(prefs, const GameScreen(params: GameParams(variant: GameVariant.resetRush)), scale: 1.3),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ResetRushRulesCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('screenshots', () {
    for (final ms in [200, 330, 400, 470, 540, 620, 720, 900]) {
      testWidgets('wipe at $ms ms', (tester) async {
        await _midWipe(tester, ms);
        await _shoot(tester, 'reset_rush_wipe_${ms}ms');
        await tester.pump(const Duration(seconds: 2));
      });
    }

    testWidgets('rules on the first game', (tester) async {
      await _setView(tester, const Size(390, 844));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(_app(prefs, const GameScreen(params: GameParams(variant: GameVariant.resetRush))));
      await tester.pump(const Duration(milliseconds: 2900));
      await _shoot(tester, 'reset_rush_rules');
    });

    for (final variant in GameVariant.values) {
      for (final ms in [0, 1500, 2500, 2950, 3300, 4000]) {
        testWidgets('${variant.wire} preview at $ms ms', (tester) async {
          await _setView(tester, const Size(240, 240));
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            _app(
              prefs,
              ColoredBox(
                color: AppTheme.card,
                child: Center(
                  child: SizedBox.square(dimension: 200, child: VariantPreview(variant: variant)),
                ),
              ),
            ),
          );
          await _frames(tester, ms);
          await _shoot(tester, 'variant_preview_${variant.wire}_${ms}ms');
        });
      }
    }
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
