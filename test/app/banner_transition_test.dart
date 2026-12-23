import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/banner_space.dart';
import 'package:suuuperxo/app/router.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/presentation/widgets/pack_offer_sheet.dart';
import 'package:suuuperxo/main.dart';

import '../features/ads/fake_ad_plugin.dart';
import '../features/store/fake_store.dart';

/// The real app with an ad showing: the banner is at the top on Play and at the bottom in a match.
void main() {
  // Never pumpAndSettle: the mascots move forever. This covers the page transition and the ad's own wait.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The app on Play with a loaded ad. Returns the fake ad plugin.
  Future<FakeAdPlugin> mount(WidgetTester tester, {Size size = const Size(430, 932)}) async {
    const notch = FakeViewPadding(top: 59, bottom: 34);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = notch
      ..viewPadding = notch;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final plugin = FakeAdPlugin(tester);
    appRouter.go('/home');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          bannerAdsReadyProvider.overrideWith((ref) async => true),
          bannerUnitIdProvider.overrideWithValue('unit'),
          storeRepositoryProvider.overrideWithValue(FakeStore()),
        ],
        child: const SuuuperXOApp(),
      ),
    );
    // The framework reports go_router announcing the first route while the app is still building; not under test here.
    tester.takeException();
    await settle(tester);
    await plugin.loaded(plugin.loads.last);
    appRouter.go('/puzzles');
    await settle(tester);
    appRouter.go('/home');
    await settle(tester);
    return plugin;
  }

  testWidgets('the page being left stays put while a match slides in, and the ad waits for it', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final plugin = await mount(tester);

    final ad = find.byType(AdWidget);
    final coins = find.byType(CoinPill);
    final adAtTop = tester.getRect(ad);
    final before = tester.getTopLeft(coins).dy;
    expect(before, greaterThan(adAtTop.bottom));

    unawaited(appRouter.push<void>('/game'));
    await tester.pump();
    for (var ms = 0; ms < 300; ms += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(GameScreen), findsOneWidget);
      expect(tester.getTopLeft(coins).dy, before, reason: 'after $ms ms');
      expect(ad.hitTestable(), findsNothing, reason: 'the ad waits, rather than landing on the page being left');
    }
    await settle(tester);
    expect(tester.getRect(ad).bottom, 932 - 34 - 8);
    expect(ad.hitTestable(), findsOneWidget);

    appRouter.go('/home');
    await settle(tester);
    expect(tester.getRect(ad), adAtTop);
    expect(tester.getTopLeft(coins).dy, before);
    expect(plugin.loads, hasLength(1), reason: 'one ad for the whole trip');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a sheet as tall as the screen stops below the ad', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester, size: const Size(390, 440));

    // A page over the tabs: its sheets cover the whole screen, unlike those opened inside a tab.
    unawaited(appRouter.push<void>('/locker/${CosmeticIds.boardLava}'));
    await settle(tester);
    showPackOffer(tester.element(find.byType(LockerItemScreen)));
    await settle(tester);
    final sheet = tester.getRect(find.byType(BottomSheet));
    expect(sheet.top, greaterThanOrEqualTo(tester.getRect(find.byType(AdWidget)).bottom));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('every route keeps clear of the ad', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(Builder(builder: (c) => SizedBox(key: ValueKey(context = c))));

    void check(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute && route.builder != null) {
          final state = GoRouterState(
            appRouter.configuration,
            uri: Uri.parse(route.path),
            matchedLocation: route.path,
            fullPath: route.path,
            pathParameters: {for (final m in RegExp(r':(\w+)').allMatches(route.path)) m[1]!: 'x'},
            pageKey: ValueKey(route.path),
          );
          expect(route.builder!(context, state), isA<BannerSpace>(), reason: route.path);
        }
        if (route is StatefulShellRoute) {
          // The shell keeps the space for its tabs; only pages over the tabs need their own.
          for (final tab in route.branches.expand((b) => b.routes)) {
            check(tab.routes);
          }
        }
      }
    }

    check(appRouter.configuration.routes);
  });
}
