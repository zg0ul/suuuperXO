import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/nav_shell.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/data/puzzle_progress_store.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzles_screen.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

void main() {
  final l10n = AppLocalizationsEn();
  late DateTime now;
  late DateTime? opened;

  /// The Puzzles tab in the real shell. The puzzle route only records which day was asked for.
  Future<ProviderContainer> mount(
    WidgetTester tester, {
    List<String> solved = const [],
    List<String> hinted = const [],
    Locale locale = const Locale('en'),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      PuzzleProgressStore.solvedKey: solved,
      PuzzleProgressStore.hintedKey: hinted,
    });
    final prefs = await SharedPreferences.getInstance();
    opened = null;
    final router = GoRouter(
      initialLocation: PuzzleRoute.tab,
      routes: [
        GoRoute(
          path: PuzzleRoute.tab,
          builder: (_, _) => const NavShell(active: NavTab.puzzles, child: PuzzlesScreen()),
        ),
        GoRoute(
          path: PuzzleRoute.path,
          builder: (_, state) {
            opened = state.extra as DateTime?;
            return const Text('puzzle');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          puzzleClockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(PuzzlesScreen)));
  }

  setUp(() => now = DateTime(2026, 12, 23, 9));

  testWidgets('the calendar shows how each day went, and a past day opens that puzzle', (tester) async {
    await mount(tester, solved: ['2026-12-21', '2026-12-22'], hinted: ['2026-12-19']);
    expect(find.text(l10n.puzzleStreak(2)), findsOneWidget);
    expect(find.bySemanticsLabel('December 22, Solved'), findsOneWidget);
    expect(find.bySemanticsLabel('December 19, Hint used'), findsOneWidget);
    expect(find.bySemanticsLabel('Today, December 23, Not solved'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('December (13|24)')), findsNothing, reason: 'no puzzle to play on those days');

    await tester.tap(find.bySemanticsLabel('December 18, Not solved'));
    await tester.pumpAndSettle();
    expect(find.text('puzzle'), findsOneWidget);
    expect(opened, DateTime(2026, 12, 18));
  });

  testWidgets('a puzzle finished with a hint is done for today: no button and no dot', (tester) async {
    final container = await mount(tester, hinted: ['2026-12-23']);
    expect(find.text(l10n.puzzleSolveToday), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.puzzlesWaiting), findsOneWidget);

    container.read(progressionProvider.notifier).recordPuzzle(day: DateTime(2026, 12, 23), today: true, hinted: true);
    await tester.pumpAndSettle();
    expect(find.text(l10n.puzzleSolveToday), findsNothing);
    expect(find.text(l10n.puzzleSolvedCard), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.puzzlesWaiting), findsNothing);
  });

  testWidgets('a new puzzle appears at midnight and when the app comes back, without reopening the tab', (
    tester,
  ) async {
    now = DateTime(2026, 12, 23, 23, 59, 30);
    await mount(tester, solved: ['2026-12-23']);
    expect(find.text(l10n.puzzleSolvedCard), findsOneWidget);

    now = DateTime(2026, 12, 24, 0, 0, 1);
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.text(l10n.puzzleSolveToday), findsOneWidget);
    expect(find.bySemanticsLabel(l10n.puzzlesWaiting), findsOneWidget);
    expect(find.text(l10n.puzzleStreak(1)), findsOneWidget, reason: 'yesterday still counts');

    now = DateTime(2026, 12, 26, 8);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('TODAY · PUZZLE #13'), findsOneWidget);
    expect(find.text(l10n.puzzleStreak(0)), findsOneWidget);
  });

  testWidgets('arrows reach earlier months, back to the first puzzle and no further', (tester) async {
    await mount(tester);
    expect(find.byTooltip('Previous month'), findsNothing, reason: 'nothing before December 2026');

    now = DateTime(2027, 1, 5, 9);
    await tester.pumpWidget(const SizedBox());
    await mount(tester, solved: ['2026-12-31']);
    expect(find.text('January'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.bySemanticsLabel('December 31, Solved'), findsOneWidget);
    IconButton arrow(String tip) =>
        tester.widget<IconButton>(find.ancestor(of: find.byTooltip(tip), matching: find.byType(IconButton)));
    expect(arrow('Previous month').onPressed, isNull);
    expect(arrow('Next month').onPressed, isNotNull);
  });

  testWidgets('days sit under their own weekday, whichever day the week starts on', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(const SizedBox());
      await mount(tester, locale: locale);
      final words = MaterialLocalizations.of(tester.element(find.byType(PuzzlesScreen)));
      // December 20, 2026 is a Sunday; narrowWeekdays starts on Sunday.
      final column = (0 - words.firstDayOfWeekIndex) % 7;
      final x = tester.getCenter(find.text('20')).dx;
      final inWeek = [for (var d = 14; d <= 31; d++) d].where((d) => find.text('$d').evaluate().isNotEmpty);
      final columns = {for (final d in inWeek) tester.getCenter(find.text('$d')).dx.round()}.toList()..sort();
      final ordered = locale.languageCode == 'ar' ? columns.reversed.toList() : columns;
      expect(ordered, hasLength(7), reason: '$locale');
      expect(ordered[column], x.round(), reason: '$locale');
    }
  });
}
