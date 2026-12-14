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
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzle_screen.dart';
import 'package:suuuperxo/features/puzzles/presentation/widgets/daily_puzzle_link.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../features/puzzles/puzzle_controller_test.dart' show directEngine;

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

void main() {
  final now = DateTime(2026, 12, 19, 9); // a Saturday: win in 3

  Future<void> pump(WidgetTester tester, Widget screen, {Locale? locale}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(390, 844) * 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      // A new key each time, so every shot starts with a fresh container instead of the last screen's state.
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          puzzleEngineProvider.overrideWithValue(directEngine),
          puzzleReplyPauseProvider.overrideWithValue(Duration.zero),
          puzzleClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RepaintBoundary(key: const ValueKey('shot'), child: screen),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('puzzle screens', (tester) async {
    await tester.runAsync(_loadBundledFonts);
    await pump(
      tester,
      const Scaffold(
        backgroundColor: AppTheme.canvas,
        body: Center(child: DailyPuzzleLink()),
      ),
    );
    await _shot(tester, 'puzzle_home_card');

    await pump(tester, const PuzzleScreen());
    await _shot(tester, 'puzzle_start');

    await tester.tap(find.text('Hint'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await _shot(tester, 'puzzle_hint');

    final start = generateDailyPuzzle(now).start;
    final winning = solutionMove(start, 3);
    final wrong = start.moves().firstWhere((m) => m != winning);
    await pump(tester, const PuzzleScreen());
    await tester.tap(find.byKey(ValueKey('b${wrong ~/ 9}c${wrong % 9}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _shot(tester, 'puzzle_missed');

    await pump(tester, const PuzzleScreen());
    var position = start;
    for (var left = 3; left > 0; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await tester.tap(find.byKey(ValueKey('b${m ~/ 9}c${m % 9}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      position = position.copy()..play(m);
      if (judged.verdict == PuzzleVerdict.solved) break;
      position.play(judged.reply!);
    }
    await tester.pump(const Duration(seconds: 2));
    await _shot(tester, 'puzzle_solved');

    await pump(tester, const PuzzleScreen(), locale: const Locale('ar'));
    await _shot(tester, 'puzzle_start_ar');
  }, skip: Platform.environment['SCREENS'] != '1'); // SCREENS=1 writes build/screens/puzzle_*.png
}
