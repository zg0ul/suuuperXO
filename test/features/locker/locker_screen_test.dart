import 'dart:async';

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
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/mini_board.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/presentation/widgets/store_section.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

import '../../fixtures/seeded_history.dart';
import '../store/fake_store.dart';

late ProviderContainer _container;

Future<void> _pumpLocker(WidgetTester tester, {int matches = 13, String start = '/locker', FakeStore? store}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({if (matches > 0) MatchHistoryStore.key: seededHistory(matches)});
  final prefs = await SharedPreferences.getInstance();
  _container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      if (store != null) storeRepositoryProvider.overrideWithValue(store),
    ],
  );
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

  group('store cards', () {
    // The Locker grid has its own coin prices and "Supporter Pack" unlock lines, so look inside the store only.
    Finder inStore(Finder finder) => find.descendant(of: find.byType(StoreSection), matching: finder);

    Future<void> showStore(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.text('Restore purchases'), 400, scrollable: find.byType(Scrollable).first);
      await _settle(tester);
    }

    testWidgets('a build with no store shows no purchase UI at all', (tester) async {
      await _pumpLocker(tester);
      expect(find.text('Remove ads'), findsNothing);
      expect(find.text('Supporter Pack'), findsNothing);
      expect(find.text('Restore purchases'), findsNothing);
    });

    testWidgets('both cards show the store price and what they include', (tester) async {
      await _pumpLocker(tester, store: FakeStore());
      await showStore(tester);
      expect(find.text('Remove ads'), findsOneWidget);
      expect(inStore(find.text('Supporter Pack')), findsOneWidget);
      expect(find.text(r'Buy for $2.99'), findsOneWidget);
      expect(find.text(r'Buy for $5.99'), findsOneWidget);
      expect(find.textContaining('6 items'), findsOneWidget);
      expect(find.text('Restore purchases'), findsOneWidget);
    });

    testWidgets('the price is the store string, not something the app formats', (tester) async {
      final store = FakeStore(
        offerList: const [
          StoreOffer(product: StoreProduct.removeAds, priceString: '2,99 €'),
          StoreOffer(product: StoreProduct.supporterPack, priceString: '5,99 €'),
        ],
      );
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      expect(find.text('Buy for 2,99 €'), findsOneWidget);
    });

    testWidgets('while offers load there is no price and nothing to buy', (tester) async {
      final store = FakeStore()..holdOffers = Completer<void>();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      expect(inStore(find.textContaining('Buy for')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      store.holdOffers!.complete();
      await _settle(tester);
      expect(find.text(r'Buy for $2.99'), findsOneWidget);
    });

    testWidgets('when offers cannot load, the cards say so calmly and never show a price', (tester) async {
      final store = FakeStore()..offerList = null;
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      expect(find.text('Store unavailable right now'), findsNWidgets(2));
      expect(inStore(find.textContaining('Buy for')), findsNothing);
      expect(find.textContaining(r'$'), findsNothing);

      store.offerList = [const StoreOffer(product: StoreProduct.removeAds, priceString: r'$2.99')];
      await tester.tap(find.text('Try again').first);
      await _settle(tester);
      expect(find.text(r'Buy for $2.99'), findsOneWidget);
      expect(find.text('Store unavailable right now'), findsOneWidget, reason: 'the pack has no offer yet');
    });

    testWidgets('owning Remove Ads thanks the player and still offers the pack', (tester) async {
      await _pumpLocker(tester, store: FakeStore(owned: {StoreIds.noAds}));
      await _settleStore(tester);
      await showStore(tester);
      expect(find.text('Ads removed, thanks!'), findsOneWidget);
      expect(find.text(r'Buy for $2.99'), findsNothing);
      expect(find.text(r'Buy for $5.99'), findsOneWidget);
    });

    testWidgets('owning the pack thanks the player on both cards', (tester) async {
      await _pumpLocker(tester, store: FakeStore(owned: {StoreIds.noAds, StoreIds.supporterPack}));
      await _settleStore(tester);
      await showStore(tester);
      expect(find.text('Ads removed, thanks!'), findsOneWidget);
      expect(find.text('Thanks for supporting!'), findsOneWidget);
      expect(inStore(find.textContaining('Buy for')), findsNothing);
    });

    testWidgets('owned shows even when the store cannot be reached (offline, from the saved copy)', (tester) async {
      final store = FakeStore(owned: {StoreIds.noAds})..offerList = null;
      await _pumpLocker(tester, store: store);
      await _settleStore(tester);
      await showStore(tester);
      expect(find.text('Ads removed, thanks!'), findsOneWidget);
    });

    testWidgets('buying shows busy state, then thanks', (tester) async {
      final store = FakeStore()..holdBuy = Completer<void>();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text(r'Buy for $2.99'));
      await tester.pump();
      expect(find.text('Buying…'), findsOneWidget);
      // Every Buy button is off while a purchase is open.
      expect(
        tester
            .widget<StickerCard>(
              find.ancestor(of: find.text(r'Buy for $5.99'), matching: find.byType(StickerCard)).first,
            )
            .onTap,
        isNull,
      );
      store.holdBuy!.complete();
      await _settle(tester);
      expect(find.text('Ads removed, thanks!'), findsOneWidget);
      expect(store.bought, [StoreProduct.removeAds]);
    });

    testWidgets('cancelling puts the Buy button back and shows no error', (tester) async {
      final store = FakeStore()..nextBuy = const PurchaseCancelled();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text(r'Buy for $2.99'));
      await _settle(tester);
      expect(find.text(r'Buy for $2.99'), findsOneWidget);
      expect(find.text('The purchase did not go through. Try again.'), findsNothing);
    });

    testWidgets('Ask to Buy shows Waiting for approval, and Buy stays so a decline can be retried', (tester) async {
      final store = FakeStore()..nextBuy = const PurchasePending();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text(r'Buy for $5.99'));
      await _settle(tester);
      expect(find.text('Waiting for approval'), findsOneWidget);
      expect(find.text(r'Buy for $5.99'), findsOneWidget);

      store.nextBuy = const PurchaseSucceeded();
      await tester.tap(find.text(r'Buy for $5.99'));
      await _settle(tester);
      expect(find.text('Waiting for approval'), findsNothing);
      expect(find.text('Thanks for supporting!'), findsOneWidget);
    });

    testWidgets('an approved Ask to Buy replaces the waiting note with thanks', (tester) async {
      final store = FakeStore()..nextBuy = const PurchasePending();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text(r'Buy for $5.99'));
      await _settle(tester);
      store.push({StoreIds.noAds, StoreIds.supporterPack});
      await _settle(tester);
      expect(find.text('Waiting for approval'), findsNothing);
      expect(find.text('Thanks for supporting!'), findsOneWidget);
    });

    testWidgets('a failed purchase says so on its card', (tester) async {
      final store = FakeStore()..nextBuy = const PurchaseFailed('networkError');
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text(r'Buy for $2.99'));
      await _settle(tester);
      expect(find.text('The purchase did not go through. Try again.'), findsOneWidget);
      expect(find.text(r'Buy for $2.99'), findsOneWidget, reason: 'so the player can try again');
    });

    testWidgets('Restore purchases reports what it found', (tester) async {
      final store = FakeStore();
      await _pumpLocker(tester, store: store);
      await showStore(tester);
      await tester.tap(find.text('Restore purchases'));
      await _settle(tester);
      expect(find.text('No purchases to restore.'), findsOneWidget);

      store
        ..nextRestore = RestoreOutcome.restored
        ..restorable = {StoreIds.noAds};
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.text('Restore purchases'));
      await _settle(tester);
      expect(find.text('Your purchases are back.'), findsOneWidget);
      expect(find.text('Ads removed, thanks!'), findsOneWidget);
    });

    testWidgets('the pack previews its six items, with a star for any the catalog lacks', (tester) async {
      await _pumpLocker(tester, store: FakeStore());
      await showStore(tester);
      final known = supporterPackItemIds.where((id) => cosmeticById(id) != null).length;
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(supporterPackItemIds.length - known));
      expect(find.byType(LockerItemArt), findsAtLeastNWidgets(known));
    });
  });

  testWidgets('a pack item names the Supporter Pack as its unlock', (tester) async {
    await _pumpLocker(tester);
    final l10n = _l10n(tester);
    const item = CosmeticDefinition(
      id: 'symbol.test_pack',
      category: CosmeticCategory.symbolStyle,
      unlock: Purchase(StoreIds.supporterPack),
    );
    expect(item.unlockText(l10n), 'Supporter Pack');
  });
}

/// Lets the entitlement sync from the store settle, as it does a moment after launch.
Future<void> _settleStore(WidgetTester tester) async {
  await _container.read(storeEntitlementsProvider.notifier).sync();
  await _settle(tester);
}
