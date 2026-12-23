import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzle_screen.dart';
import 'package:suuuperxo/features/puzzles/presentation/widgets/daily_puzzle_card.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import 'puzzle_controller_test.dart' show directEngine;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  final l10n = AppLocalizationsEn();

  /// Home with the puzzle card, and the puzzle route over it, on [now]'s day.
  Future<GoRouter> mount(
    WidgetTester tester, {
    required DateTime now,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Center(child: DailyPuzzleCard())),
        ),
        GoRoute(path: PuzzleRoute.path, builder: (_, _) => const PuzzleScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          puzzleEngineProvider.overrideWithValue(directEngine),
          puzzleReplyPauseProvider.overrideWithValue(Duration.zero),
          puzzleClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true, textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
    return router;
  }

  Future<void> openPuzzle(WidgetTester tester) async {
    await tester.tap(find.byType(DailyPuzzleCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapMove(WidgetTester tester, int m) async {
    await tester.tap(find.byKey(ValueKey('b${m ~/ 9}c${m % 9}')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('Home shows today\'s goal; the puzzle is solved by tapping and then shows on Home', (tester) async {
    final tuesday = DateTime(2026, 12, 15, 9);
    final router = await mount(tester, now: tuesday);
    expect(find.bySemanticsLabel('${l10n.puzzleTitle}, ${l10n.puzzleWinIn(2)}'), findsOneWidget);

    await openPuzzle(tester);
    expect(find.text('${l10n.puzzleNumber(2)} · Dec 15'), findsOneWidget);
    expect(find.text('${l10n.puzzleWinIn(2)} · ${l10n.puzzleYouPlayX}'), findsOneWidget);
    expect(find.text(l10n.puzzleYourMove), findsOneWidget);

    var position = generateDailyPuzzle(tuesday).start;
    for (var left = 2; left > 0; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await tapMove(tester, m);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
      if (judged.verdict == PuzzleVerdict.solved) break;
    }
    expect(find.text(l10n.puzzleSolved), findsOneWidget);
    expect(find.textContaining(l10n.puzzleStreak(1)), findsOneWidget);

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.bySemanticsLabel('${l10n.puzzleSolvedCard}, ${l10n.puzzleNextTomorrow}, ${l10n.puzzleStreak(1)}'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('a miss says so, and Try again puts the position back', (tester) async {
    final now = DateTime(2026, 12, 15, 9);
    await mount(tester, now: now);
    await openPuzzle(tester);
    final start = generateDailyPuzzle(now).start;
    final winning = solutionMove(start, 2);
    final wrong = start.moves().firstWhere((m) => m != winning);
    await tapMove(tester, wrong);
    expect(find.text(l10n.puzzleMissed), findsOneWidget);
    await tester.tap(find.text(l10n.puzzleTryAgain));
    await tester.pump();
    expect(find.text(l10n.puzzleYourMove), findsOneWidget);
  });

  testWidgets('the arrows step to earlier days and back, never before the first or after today', (tester) async {
    await mount(tester, now: DateTime(2026, 12, 15, 9));
    await openPuzzle(tester);
    IconButton arrow(String tip) =>
        tester.widget<IconButton>(find.ancestor(of: find.byTooltip(tip), matching: find.byType(IconButton)));
    expect(arrow(l10n.puzzleNext).onPressed, isNull, reason: 'no puzzles from the future');
    await tester.tap(find.byTooltip(l10n.puzzlePrevious));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('${l10n.puzzleNumber(1)} · Dec 14'), findsOneWidget);
    expect(arrow(l10n.puzzlePrevious).onPressed, isNull, reason: 'puzzle 1 is the first');
    expect(arrow(l10n.puzzleNext).onPressed, isNotNull);
  });

  testWidgets('solving an earlier day does not promise a new puzzle tomorrow', (tester) async {
    await mount(tester, now: DateTime(2026, 12, 15, 9));
    await openPuzzle(tester);
    await tester.tap(find.byTooltip(l10n.puzzlePrevious));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    var position = generateDailyPuzzle(DateTime(2026, 12, 14)).start;
    for (var left = 2; left > 0; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await tapMove(tester, m);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
      if (judged.verdict == PuzzleVerdict.solved) break;
    }
    expect(find.text(l10n.puzzleSolved), findsOneWidget);
    expect(find.textContaining(l10n.puzzleSolvedBody), findsNothing);
    expect(find.text(l10n.puzzleStreak(1)), findsNothing, reason: 'a late solve starts no streak');
    expect(find.text(l10n.puzzleSolvedLate), findsOneWidget);
  });

  testWidgets('a weekend puzzle is a win in 3', (tester) async {
    await mount(tester, now: DateTime(2026, 12, 19, 20));
    expect(find.bySemanticsLabel('${l10n.puzzleTitle}, ${l10n.puzzleWinIn(3)}'), findsOneWidget);
  });

  testWidgets('no overflow at 320x568 and 1.3x text', (tester) async {
    await mount(tester, now: DateTime(2026, 12, 15, 9), size: const Size(320, 568), textScale: 1.3);
    expect(tester.takeException(), isNull);
    await openPuzzle(tester);
    expect(tester.takeException(), isNull);
  });
}
