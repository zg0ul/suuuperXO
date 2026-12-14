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
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/coached_game_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/how_to_play_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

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

/// The bot never answers on its own here; the walk plays its moves, so every screen is the same each run.
const _neverAnswers = Duration(hours: 1);

Future<GameController> _pump(
  WidgetTester tester,
  Widget screen, {
  required Size size,
  double scale = 1,
  Locale? locale,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  final controller = container.read(gameControllerProvider.notifier)
    ..startGame(bot: BotDifficulty.easy, botPause: _neverAnswers);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(key: const ValueKey('shot'), child: screen),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 300));
  return controller;
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('build/screens/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

/// The coached game through each kind of tip: the opening, a send, a board won, a free move each way.
/// Calls [onStep] on each screen.
Future<void> _walk(WidgetTester tester, GameController game, Future<void> Function(String) onStep) async {
  Future<void> play(int board, int cell) async {
    game.makeMove(board, cell);
    await tester.pump();
    // Let the mark pop in and the arrow draw.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 1200));
  }

  await onStep('opening');
  await play(4, 0);
  await onStep('you_sent');
  await play(0, 8);
  await onStep('ola_sent');
  // On to O taking the left board, X sending O back there, and O's free move.
  for (final (b, c) in [(8, 3), (3, 4), (4, 3), (3, 6), (6, 3)]) {
    game.makeMove(b, c);
  }
  await play(3, 2);
  await onStep('ola_won_board');
  await play(2, 3);
  await onStep('ola_free');
  await play(5, 0);
  await onStep('after_ola_free');
  // Unmount, then let the bot's pending pause and the cell animations run out.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(_neverAnswers);
}

Widget _coached() => CoachedGameScreen(onLeave: () {}, onPlayForReal: () {});

void main() {
  setUpAll(_loadBundledFonts);

  testWidgets('the coached game has no overflow at 320x568 and 1.3x text on any tip', (tester) async {
    final game = await _pump(tester, _coached(), size: const Size(320, 568), scale: 1.3);
    await _walk(tester, game, (_) async => expect(tester.takeException(), isNull));
  });

  testWidgets('How to play has no overflow at 320x568 and 1.3x text, top to bottom', (tester) async {
    await _pump(tester, const HowToPlayScreen(), size: const Size(320, 568), scale: 1.3);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Win the big board'), 200);
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the welcome has no overflow at 320x568 and 1.3x text', (tester) async {
    await _pump(
      tester,
      WelcomeScreen(onLearn: () {}, onPlay: () {}),
      size: const Size(320, 568),
      scale: 1.3,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  group('screenshots', () {
    testWidgets('coached game', (tester) async {
      final game = await _pump(tester, _coached(), size: const Size(390, 844));
      await _walk(tester, game, (name) => _shot(tester, 'coach_$name'));
    });

    testWidgets('welcome', (tester) async {
      await _pump(
        tester,
        WelcomeScreen(onLearn: () {}, onPlay: () {}),
        size: const Size(390, 844),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'welcome');
    });

    testWidgets('in Arabic', (tester) async {
      const ar = Locale('ar');
      await _pump(
        tester,
        WelcomeScreen(onLearn: () {}, onPlay: () {}),
        size: const Size(390, 844),
        locale: ar,
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'ar_welcome');
      await _pump(tester, const HowToPlayScreen(), size: const Size(390, 1960), locale: ar);
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'ar_how_to_play');
      final game = await _pump(tester, _coached(), size: const Size(390, 844), locale: ar);
      await _walk(
        tester,
        game,
        (name) => name == 'you_sent' || name == 'ola_free' ? _shot(tester, 'ar_coach_$name') : Future.value(),
      );
    });

    testWidgets('How to play', (tester) async {
      await _pump(tester, const HowToPlayScreen(), size: const Size(390, 844));
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'how_to_play');
      await tester.scrollUntilVisible(find.text('Win the big board'), 200);
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'how_to_play_end');
    });

    testWidgets('How to play, every rule at once', (tester) async {
      await _pump(tester, const HowToPlayScreen(), size: const Size(390, 1960));
      await tester.pump(const Duration(milliseconds: 600));
      await _shot(tester, 'how_to_play_full');
    });

    testWidgets('coached game at 320', (tester) async {
      final game = await _pump(tester, _coached(), size: const Size(320, 568), scale: 1.3);
      await _walk(tester, game, (name) => name == 'ola_free' ? _shot(tester, 'coach_small_$name') : Future.value());
    });

    testWidgets('free-move lines in an ordinary match', (tester) async {
      final game = await _pump(
        tester,
        const GameScreen(params: GameParams(vsBot: true, difficulty: BotDifficulty.easy)),
        size: const Size(390, 844),
      );
      for (final (b, c) in [(4, 0), (0, 8), (8, 3), (3, 4), (4, 3), (3, 6), (6, 3), (3, 2), (2, 3)]) {
        game.makeMove(b, c);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 1200));
      await _shot(tester, 'free_move_bot');
      game.makeMove(5, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 1200));
      await _shot(tester, 'free_move_bot_had');
      game.makeMove(0, 1);
      game.makeMove(1, 3);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 1200));
      await _shot(tester, 'free_move_yours');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(_neverAnswers);
    });
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
