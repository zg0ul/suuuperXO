import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/banner_placement.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/app/splash_route.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

void main() {
  test('the banner sits on top wherever there is a back button, and at the bottom of anything played like a match', () {
    expect(bannerPlacementFor('/splash'), BannerPlacement.none);
    for (final top in [
      '/home',
      '/puzzles',
      '/locker',
      '/me',
      '/modes',
      '/settings',
      '/setup',
      '/play-together',
      '/locker/x',
      HowToPlayRoute.path,
      PuzzleRoute.path,
    ]) {
      expect(bannerPlacementFor(top), BannerPlacement.top, reason: top);
    }
    for (final match in ['/game', '/room/abc123', HowToPlayRoute.practice]) {
      expect(bannerPlacementFor(match), BannerPlacement.bottom, reason: match);
    }
  });

  test('ads, with their consent form and tracking prompt, never start on the rules, practice or a puzzle', () {
    for (final menu in ['/home', '/puzzles', '/locker', '/me', '/settings', '/setup']) {
      expect(adsMayStartOn(menu), isTrue, reason: menu);
    }
    for (final other in [
      '',
      '/splash',
      '/game',
      '/room/abc123',
      HowToPlayRoute.path,
      HowToPlayRoute.practice,
      PuzzleRoute.path,
    ]) {
      expect(adsMayStartOn(other), isFalse, reason: other);
    }
  });

  // Wired like main.dart. go_router announces the first route while the app is still building, so the
  // banner frame never hears it and keeps the location it saw before any route existed.
  testWidgets('no banner on the first screen, before the router has announced a route', (tester) async {
    final router = GoRouter(
      initialLocation: SplashRoute.path,
      routes: [
        GoRoute(path: SplashRoute.path, builder: (_, _) => const SizedBox()),
        GoRoute(path: '/home', builder: (_, _) => const SizedBox()),
      ],
    );
    addTearDown(router.dispose);
    late BannerPlacement placement;
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => ListenableBuilder(
          listenable: router.routerDelegate,
          builder: (context, _) {
            placement = bannerPlacementFor(currentLocation(router.routerDelegate.currentConfiguration));
            return child!;
          },
        ),
      ),
    );
    // The framework reports go_router's mid-build notification; that is the behaviour under test.
    tester.takeException();
    await tester.pump();
    expect(placement, BannerPlacement.none);

    router.go('/home');
    await tester.pump();
    expect(placement, BannerPlacement.top);
  });
}
