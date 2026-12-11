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
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/mode/presentation/screens/mode_screen.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/features/setup/presentation/screens/setup_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

import '../fixtures/seeded_history.dart';

final _screens = <String, (Widget, NavTab?)>{
  'home': (const HomeScreen(), NavTab.home),
  'stats': (const StatsScreen(), NavTab.stats),
  'settings': (const SettingsScreen(), NavTab.settings),
  'mode': (const ModeScreen(), NavTab.play),
  'locker': (const LockerScreen(), NavTab.locker),
  'locker_item': (const LockerItemScreen(itemId: 'symbol.pixel'), null),
  'setup_bot': (const SetupScreen(params: SetupParams(mode: GameMode.classic, vsBot: true)), null),
  'setup_pass': (const SetupScreen(params: SetupParams(mode: GameMode.speed)), null),
};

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

String _seedHistory() {
  MatchSummary m(int i, MatchOutcome o, {BotDifficulty? bot, bool online = false, int moves = 40}) => MatchSummary(
    matchId: 'm$i',
    completedAt: DateTime(2026, 12, 8 - i),
    mode: GameMode.classic,
    bot: bot,
    outcome: o,
    moveCount: moves,
    online: online,
  );
  return jsonEncode([
    for (final s in [
      m(0, MatchOutcome.win, bot: BotDifficulty.hard, moves: 42),
      m(1, MatchOutcome.loss, online: true, moves: 57),
      m(2, MatchOutcome.win, bot: BotDifficulty.medium, moves: 38),
      m(3, MatchOutcome.draw, bot: BotDifficulty.hard, moves: 81),
      m(4, MatchOutcome.win, bot: BotDifficulty.easy, moves: 30),
      m(5, MatchOutcome.loss, bot: BotDifficulty.impossible, moves: 64),
    ])
      s.toJson(),
  ]);
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  NavTab? tab, {
  Size size = const Size(390, 844),
  double scale = 1,
  int? matches,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    MatchHistoryStore.key: matches == null ? _seedHistory() : seededHistory(matches),
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Material(
          color: AppTheme.canvas,
          child: RepaintBoundary(
            key: const ValueKey('shot'),
            child: ColoredBox(
              color: AppTheme.canvas,
              child: Column(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (context) =>
                          MediaQuery.removePadding(context: context, removeBottom: true, child: screen),
                    ),
                  ),
                  if (tab != null) MediaQuery.withNoTextScaling(child: BottomNavWidget(active: tab)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> _capture(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    final file = File('build/screens/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  // The tab row scrolls horizontally, so a chip (Effects) can start off screen.
  await tester.ensureVisible(find.text(label).first);
  await tester.pump();
  await tester.tap(find.text(label).first);
  // Entry animations (placement demos) start on the first frame, so run a few frames to let them finish.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 600));
  }
}

void main() {
  setUpAll(_loadBundledFonts);

  for (final MapEntry(key: name, value: (screen, tab)) in _screens.entries) {
    testWidgets('$name has no overflow at 320x568 and 1.3x text', (tester) async {
      await _pump(tester, screen, tab, size: const Size(320, 568), scale: 1.3);
      expect(tester.takeException(), isNull);
    });
  }

  group('screenshots', () {
    for (final (tab, name) in [
      ('Characters', 'characters'),
      ('Symbols', 'symbols'),
      ('Boards', 'boards'),
      ('Effects', 'effects'),
    ]) {
      testWidgets('capture locker $name', (tester) async {
        // Tall viewport so the whole scrolling page (grid, unlock list, ads card) is in the shot.
        await _pump(tester, const LockerScreen(), NavTab.locker, matches: 13, size: const Size(390, 1300));
        await _tapLabel(tester, tab);
        await _capture(tester, 'locker_$name');
      });
    }
    for (final (mode, name) in [('Mini board', 'mini'), ('Full board', 'full')]) {
      testWidgets('capture locker item $name', (tester) async {
        await _pump(tester, const LockerItemScreen(itemId: 'symbol.pixel'), null, matches: 13);
        if (name == 'mini') {
          final board = find.byKey(const ValueKey('shot'));
          final origin = tester.getTopLeft(board);
          await tester.tapAt(origin + const Offset(120, 330));
          // The first pump only starts the pop animation; the later ones let it run to its end.
          for (var i = 0; i < 3; i++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
        } else {
          await _tapLabel(tester, mode);
        }
        await _capture(tester, 'locker_item_$name');
        // flutter_animate schedules a zero-length timer per placed mark; unmount and flush it.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 50));
      });
    }
    testWidgets('capture locker item character', (tester) async {
      await _pump(tester, const LockerItemScreen(itemId: 'character.bloo'), null, matches: 13);
      await _capture(tester, 'locker_item_character');
    });

    for (final MapEntry(key: name, value: (screen, tab)) in _screens.entries) {
      testWidgets('capture $name', (tester) async {
        await _pump(tester, screen, tab);
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          final file = File('build/screens/$name.png')..createSync(recursive: true);
          file.writeAsBytesSync(bytes.buffer.asUint8List());
        });
      });
    }
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
