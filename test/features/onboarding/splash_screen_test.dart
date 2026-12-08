import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<(SharedPreferences, ProviderContainer)> pumpSplash(WidgetTester tester, Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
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

  testWidgets('first launch shows the slides; skipping marks onboarding done', (tester) async {
    final (sp, _) = await pumpSplash(tester, {});
    expect(find.text('HOME'), findsNothing);
    final skip = find.text(AppLocalizationsEn().skip);
    expect(skip, findsOneWidget);

    await tester.tap(skip);
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), true);
  });

  testWidgets('later launches go straight from the splash to /home', (tester) async {
    await pumpSplash(tester, {onboardingDoneKey: true});
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text(AppLocalizationsEn().skip), findsNothing);
  });
}
