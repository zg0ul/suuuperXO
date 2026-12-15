import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/locker_route.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/mini_board.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

import '../../fixtures/seeded_history.dart';

late ProviderContainer _container;

Future<void> _pumpLocker(WidgetTester tester, {int matches = 13, String start = '/locker'}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({if (matches > 0) MatchHistoryStore.key: seededHistory(matches)});
  final prefs = await SharedPreferences.getInstance();
  _container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(_container.dispose);
  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(
          body: Text('home-screen'),
          bottomNavigationBar: BottomNavWidget(active: NavTab.home),
        ),
      ),
      GoRoute(path: '/locker', builder: (_, _) => const LockerScreen()),
      GoRoute(
        path: LockerItemRoute.path,
        name: LockerItemRoute.name,
        builder: (_, s) => LockerItemScreen(itemId: s.pathParameters[LockerItemRoute.itemId]!),
      ),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: _container,
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  // Never pumpAndSettle: the mascot's ticker runs forever.
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

AppLocalizations _l10n(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(Scaffold).first));

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).first);
  await _settle(tester);
}

void main() {
  testWidgets('tabs switch the browsed category; effects lists placements and available celebrations', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    expect(find.text('Ola'), findsOneWidget);
    expect(find.text('Chunky'), findsNothing);

    await _tapText(tester, l10n.lockerTabSymbols);
    expect(find.text('Chunky'), findsOneWidget);
    expect(find.text('Ola'), findsNothing);

    await _tapText(tester, l10n.lockerTabBoards);
    expect(find.text('Forest'), findsOneWidget);

    await _tapText(tester, l10n.lockerTabEffects);
    expect(find.text('Stamp'), findsOneWidget);
    // Confetti is the default celebration: it has to stay listed, or whoever equips Fireworks could not go back.
    expect(find.text('Confetti'), findsOneWidget);
    // Locked, so it is also in the "Unlock next" list.
    expect(find.text('Fireworks'), findsWidgets);
    expect(find.text('Mascot Dance'), findsNothing);
  });

  testWidgets('a locked item shows real progress from match history', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    await _tapText(tester, l10n.lockerTabSymbols);

    expect(find.text(l10n.lockerUnlockNext), findsOneWidget);
    expect(find.text('Complete 20 matches'), findsOneWidget);
    expect(find.text('13 / 20 matches'), findsOneWidget);
    // Doodle and Brush are level rewards, each with its own bar.
    expect(find.text('Reach level 3'), findsOneWidget);
    expect(find.text('Level 1 / 3'), findsOneWidget);
    expect(find.text('Reach level 7'), findsOneWidget);
    expect(find.text('Level 1 / 7'), findsOneWidget);
    expect(find.byType(StickerProgressBar), findsNWidgets(3));
    expect(find.bySemanticsLabel(RegExp('Pixel symbol style, locked')), findsWidgets);
  });

  testWidgets('with no history the next unlock starts at zero', (tester) async {
    await _pumpLocker(tester, matches: 0);
    final l10n = _l10n(tester);
    await _tapText(tester, l10n.lockerTabSymbols);
    expect(find.text('0 / 20 matches'), findsOneWidget);
  });

  testWidgets('equipping an owned item from its detail updates the loadout', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    await _tapText(tester, l10n.lockerTabSymbols);
    expect(_container.read(equippedSymbolStyleProvider), 'symbol.neon');

    await _tapText(tester, 'Chunky');
    expect(find.byType(LockerItemScreen), findsOneWidget);
    await _tapText(tester, l10n.lockerEquip);

    expect(_container.read(equippedSymbolStyleProvider), 'symbol.chunky');
    // Now equipped: the action is the disabled "Equipped" button.
    expect(find.text(l10n.lockerEquip), findsNothing);
    expect(find.text(l10n.equipped), findsWidgets);
  });

  testWidgets('a locked item cannot be equipped but its preview renders and is playable', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    await _tapText(tester, l10n.lockerTabSymbols);
    await _tapText(tester, 'Pixel');

    expect(find.text(l10n.lockerEquip), findsNothing);
    expect(find.descendant(of: find.byType(LockerItemScreen), matching: find.text('13 / 20 matches')), findsOneWidget);
    final detail = find.byType(LockerItemScreen);
    final board = find.descendant(of: detail, matching: find.byType(MiniBoard));
    expect(board, findsOneWidget);
    expect(_container.read(loadoutProvider.notifier).equip('symbol.pixel'), isFalse);
    expect(_container.read(equippedSymbolStyleProvider), 'symbol.neon');

    // Tapping a cell places a mark in the candidate style.
    final symbols = find.descendant(of: detail, matching: find.byType(SymbolView));
    expect(symbols, findsNothing);
    await tester.tapAt(tester.getTopLeft(board) + const Offset(40, 40));
    await _settle(tester);
    final marks = tester.widgetList<SymbolView>(symbols).toList();
    expect(marks, hasLength(1));
    expect(marks.single.styleId, 'symbol.pixel');
  });

  testWidgets('an unreleased item opened by link reads as locked and cannot be equipped', (tester) async {
    await _pumpLocker(tester, start: '/locker/victory.mascot_dance');
    final l10n = _l10n(tester);
    expect(find.text(l10n.lockerStatusOwned), findsNothing);
    expect(find.text(l10n.lockerEquip), findsNothing);
  });

  testWidgets('previewing a board theme shows it without changing the loadout', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    await _tapText(tester, l10n.lockerTabBoards);
    await _tapText(tester, 'Neon Arcade');
    await _tapText(tester, l10n.lockerFullBoard);

    final scoped = ProviderScope.containerOf(tester.element(find.byType(MetaBoardWidget)));
    expect(scoped.read(equippedBoardThemeProvider).id, 'board.neon_arcade');
    expect(scoped.read(markColorsProvider).x, (cosmeticById('board.neon_arcade')! as BoardThemeDefinition).you);
    expect(_container.read(equippedBoardThemeProvider).id, 'board.default_dark');
    expect(_container.read(loadoutProvider)[CosmeticCategory.boardTheme], 'board.default_dark');
  });

  testWidgets('the Locker tab is reachable from the nav bar', (tester) async {
    await _pumpLocker(tester, start: '/home');
    expect(find.text('home-screen'), findsOneWidget);
    await tester.tap(find.text('Locker'));
    await _settle(tester);
    expect(find.byType(LockerScreen), findsOneWidget);
  });

  testWidgets('the locker does not advertise an ad-removal purchase that does not exist yet', (tester) async {
    await _pumpLocker(tester);
    // App Review rejects placeholder features (guideline 2.1). The card returns with the real purchase.
    expect(find.textContaining(RegExp('remove ads|coming soon', caseSensitive: false)), findsNothing);
  });
}
