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
import 'package:suuuperxo/app/nav_shell.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/mode/presentation/screens/mode_screen.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/data/puzzle_progress_store.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzles_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

import '../fixtures/seeded_history.dart';

const _screens = <String, (Widget, NavTab?)>{
  'play': (HomeScreen(), NavTab.play),
  'puzzles': (PuzzlesScreen(), NavTab.puzzles),
  'locker': (LockerScreen(), NavTab.locker),
  'me': (StatsScreen(), NavTab.me),
  'modes': (ModeScreen(), null),
};

/// The strip `AdBannerFrame` puts on top of a menu: the 50 pt banner with 4 above and 8 below.
const _adStrip = 62.0;

/// Every tab with a week of puzzles behind it: large and small phones, English and Arabic, large text, with an ad.
const _setups = <String, ({Size size, Locale locale, double scale, bool solved, bool ad})>{
  'en': (size: Size(390, 844), locale: Locale('en'), scale: 1, solved: false, ad: false),
  'en_solved': (size: Size(390, 844), locale: Locale('en'), scale: 1, solved: true, ad: false),
  'ar': (size: Size(390, 844), locale: Locale('ar'), scale: 1, solved: false, ad: false),
  'en_ad': (size: Size(390, 844), locale: Locale('en'), scale: 1, solved: false, ad: true),
  'ar_ad': (size: Size(390, 844), locale: Locale('ar'), scale: 1, solved: true, ad: true),
  'se': (size: Size(375, 667), locale: Locale('en'), scale: 1, solved: false, ad: false),
  'small_large_text': (size: Size(320, 568), locale: Locale('en'), scale: 1.3, solved: false, ad: false),
  'small_large_text_ar': (size: Size(320, 568), locale: Locale('ar'), scale: 1.3, solved: true, ad: false),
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

void main() {
  setUpAll(_loadBundledFonts);
  final capture = Platform.environment['SCREENS'] == '1'; // SCREENS=1 also writes build/screens/tabs_*.png

  for (final MapEntry(key: setup, value: v) in _setups.entries) {
    testWidgets('the tabs and the mode list fit ($setup)', (tester) async {
      final notch = v.size.height > 700;
      final padding = FakeViewPadding(top: (notch ? 94 : 40) + (v.ad ? _adStrip * 2 : 0), bottom: notch ? 68 : 0);
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = v.size * 2;
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        MatchHistoryStore.key: seededHistory(13),
        PuzzleProgressStore.solvedKey: [
          for (final d in [14, 16, 17, 20, 21, 22, if (v.solved) 23]) '2026-12-$d',
        ],
        PuzzleProgressStore.hintedKey: ['2026-12-19'],
      });
      final prefs = await SharedPreferences.getInstance();
      for (final MapEntry(key: name, value: (screen, tab)) in _screens.entries) {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              puzzleClockProvider.overrideWithValue(() => DateTime(2026, 12, 23, 9)),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.theme,
              locale: v.locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(v.scale)),
                child: child!,
              ),
              home: RepaintBoundary(
                key: const ValueKey('shot'),
                child: tab == null ? screen : NavShell(active: tab, child: screen),
              ),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull, reason: name);
        if (tab == NavTab.play && v.size == const Size(390, 844)) {
          final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
          expect(scroll.position.maxScrollExtent, 0, reason: 'Play fits a standard phone without scrolling');
        }
        if (!capture) continue;
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
          final bytes = (await (await boundary.toImage(pixelRatio: 2)).toByteData(format: ui.ImageByteFormat.png))!;
          File('build/screens/tabs_${setup}_$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes.buffer.asUint8List());
        });
      }
    });
  }
}
