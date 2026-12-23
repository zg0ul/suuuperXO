import 'package:go_router/go_router.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/app/splash_route.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

/// The banner sits at the top of every screen with a header, so the back button and coins stay put from one screen to
/// the next, and at the bottom of anything played like a match (offline game, online room, practice).
///
/// An empty path means none. go_router announces the first route while the app is still building,
/// so the banner frame keeps seeing "no route yet" on the first screen until the next navigation.
BannerPlacement bannerPlacementFor(String path) {
  if (path.isEmpty || path == SplashRoute.path) return BannerPlacement.none;
  return _playedLikeAMatch(path) ? BannerPlacement.bottom : BannerPlacement.top;
}

/// Whether ads may start here, which can open the consent form and the tracking prompt: on menus only, never while
/// someone plays, learns the rules or solves a puzzle.
bool adsMayStartOn(String path) =>
    bannerPlacementFor(path) == BannerPlacement.top && path != HowToPlayRoute.path && path != PuzzleRoute.path;

bool _playedLikeAMatch(String path) => path == '/game' || path.startsWith('/room/') || path == HowToPlayRoute.practice;

/// The screen on top, including one pushed over a tab (`/game` over `/home`). `uri` only names the base location.
String currentLocation(RouteMatchList matches) => matches.isEmpty ? '' : matches.last.matchedLocation;
