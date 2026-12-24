import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

late SharedPreferences _prefs;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  Future<GoRouter> pumpNav(WidgetTester tester, {bool puzzleWaiting = false}) async {
    final router = GoRouter(
      initialLocation: '/me',
      routes: [
        for (final tab in NavTab.values)
          GoRoute(
            path: tab.path,
            builder: (_, _) => Scaffold(
              body: Center(child: Text(tab.path)),
              bottomNavigationBar: BottomNavWidget(active: tab, puzzleWaiting: puzzleWaiting),
            ),
          ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(_prefs)],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('renders four tabs, marks the active one selected, and navigates on tap', (tester) async {
    final semantics = tester.ensureSemantics();
    final router = await pumpNav(tester);

    for (final label in ['Play', 'Puzzles', 'Locker', 'Me']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Me')),
      matchesSemantics(label: 'Me', isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Locker')),
      matchesSemantics(label: 'Locker', isButton: true, hasSelectedState: true, hasTapAction: true),
    );

    // Tapping the active tab is a no-op.
    await tester.tap(find.bySemanticsLabel('Me'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/me');

    await tester.tap(find.bySemanticsLabel('Play'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/home');

    semantics.dispose();
  });

  testWidgets('a waiting puzzle is announced on the Puzzles tab', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpNav(tester, puzzleWaiting: true);
    expect(find.bySemanticsLabel('Puzzles, new puzzle today'), findsOneWidget);
    expect(find.text('Puzzles'), findsOneWidget, reason: 'the visible label stays short');
    semantics.dispose();
  });
}
