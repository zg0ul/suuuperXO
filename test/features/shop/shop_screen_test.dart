import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/board_theme.dart';
import 'package:suuuperxo/features/shop/presentation/screens/shop_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

void main() {
  testWidgets('tapping a theme tile applies and equips it; Remove Ads has no action', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ShopScreen(),
        ),
      ),
    );

    final l10n = AppLocalizations.of(tester.element(find.byType(ShopScreen)));
    expect(find.text(l10n.equipped), findsOneWidget);

    await tester.tap(find.text(BoardTheme.neonArcade.label(l10n)));
    await tester.pump();

    final s = container.read(appSettingsProvider);
    expect(s.boardTheme, BoardTheme.neonArcade);
    expect(s.xColor, BoardTheme.neonArcade.x);
    expect(find.text(l10n.equipped), findsOneWidget);

    expect(find.text(l10n.comingSoon), findsOneWidget);
    expect(find.descendant(of: find.byType(ShopScreen), matching: find.byType(ButtonStyleButton)), findsNothing);
    final before = container.read(appSettingsProvider);
    await tester.tap(find.text(l10n.removeAds));
    expect(container.read(appSettingsProvider), same(before));
  });
}
