import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<GoRouter> pumpNav(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/stats',
      routes: [
        for (final path in ['/home', '/stats', '/modes', '/shop', '/settings'])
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

    for (final label in ['Home', 'Stats', 'Play', 'Shop', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Stats')),
      matchesSemantics(label: 'Stats', isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Shop')),
      matchesSemantics(label: 'Shop', isButton: true, hasSelectedState: true, hasTapAction: true),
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
}
