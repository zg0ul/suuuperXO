import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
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

  Future<SharedPreferences> pumpSplash(WidgetTester tester, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/splash',
      routes: [
        GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
        GoRoute(
          path: HowToPlayRoute.path,
          builder: (_, _) => const Scaffold(body: Text('RULES')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(sp), appAnalyticsProvider.overrideWithValue(analytics)],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 600));
    return sp;
  }

  testWidgets('first launch asks whether you know how to play; "I know" goes Home and is remembered', (tester) async {
    final l10n = AppLocalizationsEn();
    final sp = await pumpSplash(tester, {});
    expect(find.text(l10n.welcomeTitle), findsOneWidget);
    expect(find.text('HOME'), findsNothing);

    await tester.tap(find.text(l10n.welcomePlay));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), true);
    expect(analytics.completed, 1);
  });

  testWidgets('"Learn how to play" opens the rules and is remembered too', (tester) async {
    final l10n = AppLocalizationsEn();
    final sp = await pumpSplash(tester, {});
    await tester.tap(find.text(l10n.welcomeLearn));
    await tester.pumpAndSettle();
    expect(find.text('RULES'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), true);
    expect(analytics.completed, 1);
  });

  testWidgets('later launches go straight from the splash to /home', (tester) async {
    await pumpSplash(tester, {onboardingDoneKey: true});
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().welcomeTitle), findsNothing);
  });
}
