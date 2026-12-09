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

  Future<GoRouter> pumpNav(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/stats',
      routes: [
        for (final path in ['/home', '/stats', '/modes', '/locker', '/settings'])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(
              body: Center(child: Text(path)),
              bottomNavigationBar: BottomNavWidget(active: path == '/stats' ? NavTab.stats : NavTab.home),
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

  testWidgets('renders five tabs, marks the active one selected, and navigates on tap', (tester) async {
    final semantics = tester.ensureSemantics();
    final router = await pumpNav(tester);

    for (final label in ['Home', 'Stats', 'Play', 'Locker', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Stats')),
      matchesSemantics(label: 'Stats', isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Locker')),
      matchesSemantics(label: 'Locker', isButton: true, hasSelectedState: true, hasTapAction: true),
    );

    // Tapping the active tab is a no-op.
    await tester.tap(find.bySemanticsLabel('Stats'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/stats');

    await tester.tap(find.bySemanticsLabel('Play'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/modes');

    semantics.dispose();
  });

  testWidgets('every label stays visible and Play is a 64pt sticker raised above the bar', (tester) async {
    await pumpNav(tester);
    for (final label in ['Home', 'Stats', 'Locker', 'Settings']) {
      expect(find.text(label), findsOneWidget);
    }
    final play = tester.getRect(find.text('Play'));
    final stats = tester.getRect(find.text('Stats'));
    // The Play sticker rises above the side tabs.
    expect(play.top, lessThan(stats.top));
    final square = tester.getRect(find.ancestor(of: find.text('Play'), matching: find.byType(AnimatedContainer)).first);
    expect(square.width, greaterThanOrEqualTo(64));
  });
}
