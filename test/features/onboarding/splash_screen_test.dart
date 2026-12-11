import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _CountingAnalytics extends NoopAnalytics {
  _CountingAnalytics();
  int completed = 0;

  @override
  void onboardingComplete() => completed++;
}

void main() {
  final analytics = _CountingAnalytics();
  setUp(() => analytics.completed = 0);

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<(SharedPreferences, ProviderContainer)> pumpSplash(WidgetTester tester, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp), appAnalyticsProvider.overrideWithValue(analytics)],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump();
    return (sp, container);
  }

  testWidgets('first launch shows the tutorial; skipping marks onboarding done', (tester) async {
    final (sp, _) = await pumpSplash(tester, {});
    expect(find.text('HOME'), findsNothing);
    final skip = find.text(AppLocalizationsEn().skip);
    expect(skip, findsOneWidget);

    await tester.tap(skip);
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), true);
    expect(analytics.completed, 1);
  });

  Future<void> tapCell(WidgetTester tester, int board, int cell) async {
    await tester.tap(find.byKey(ValueKey('b${board}c$cell')));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('tapping the real cells walks all three steps, wrong taps do not advance', (tester) async {
    final l10n = AppLocalizationsEn();
    final (sp, _) = await pumpSplash(tester, {});
    expect(find.text(l10n.tutorialStep1Prompt), findsOneWidget);

    // Step 1: an inactive board, then a legal-but-wrong cell: nothing advances.
    await tapCell(tester, 0, 0);
    expect(find.text(l10n.tutorialStep1Prompt), findsOneWidget);
    await tapCell(tester, 4, 1);
    expect(find.text(l10n.tutorialStep1Nudge), findsOneWidget);
    expect(find.text(l10n.tutorialNext), findsNothing);
    await tapCell(tester, 4, 5);
    expect(find.text(l10n.tutorialStep1Won), findsOneWidget);

    // Step 2: the centre cell would send Ola to a finished board, so it is refused.
    await tester.tap(find.text(l10n.tutorialNext));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(l10n.tutorialStep2Prompt), findsOneWidget);
    await tapCell(tester, 0, 4);
    expect(find.text(l10n.tutorialStep2Nudge), findsOneWidget);
    await tapCell(tester, 0, 1);
    expect(find.text(l10n.tutorialStep2Thinking(l10n.tutorialPosition('1'))), findsOneWidget);
    await tapCell(tester, 0, 2); // Ola is thinking: the board is locked
    await tester.pump(const Duration(seconds: 1));

    // Step 3: Ola answered in cell 8 of board 1, so only board 8 is legal.
    expect(find.text(l10n.tutorialStep3Prompt(l10n.tutorialPosition('8'))), findsOneWidget);
    await tapCell(tester, 3, 3);
    expect(find.text(l10n.tutorialStep3Prompt(l10n.tutorialPosition('8'))), findsOneWidget);
    await tapCell(tester, 8, 3);
    expect(find.text(l10n.tutorialFinishPrompt), findsOneWidget);
    expect(find.text(l10n.tutorialFreeMove), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), isNull);

    await tester.tap(find.text(l10n.tutorialLetsPlay));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), true);
    expect(analytics.completed, 1);
  });

  testWidgets('a second tap before the rebuild cannot play Ola\'s turn', (tester) async {
    final l10n = AppLocalizationsEn();
    await pumpSplash(tester, {});
    await tapCell(tester, 4, 5);
    await tester.tap(find.text(l10n.tutorialNext));
    await tester.pump(const Duration(milliseconds: 50));
    // Two taps in the same frame. Cell 0 sends Ola back to this same board, so the second cell is still enabled
    // and would be a legal move for Ola.
    await tester.tap(find.byKey(const ValueKey('b0c0')));
    await tester.tap(find.byKey(const ValueKey('b0c2')));
    await tester.pump(const Duration(seconds: 1));
    // The stray second tap must not have been played: Ola answered once, on her own.
    expect(find.descendant(of: find.byKey(const ValueKey('b0c2')), matching: find.byType(SymbolView)), findsNothing);
    expect(find.textContaining(l10n.tutorialStep3Title), findsOneWidget);
    expect(find.text(l10n.tutorialFinishPrompt), findsNothing);
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('later launches go straight from the splash to /home', (tester) async {
    await pumpSplash(tester, {onboardingDoneKey: true});
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().skip), findsNothing);
  });
}
