import 'package:go_router/go_router.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/app/splash_route.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

/// The banner sits at the bottom in a match (offline game, online room) and the daily puzzle, at the top on menus,
/// and stays off during onboarding and How to play.
///
/// An empty path also means none. go_router announces the first route while the app is still building,
/// so the banner frame keeps seeing "no route yet" on the first screen until the next navigation.
BannerPlacement bannerPlacementFor(String path) {
  if (path.isEmpty || path == SplashRoute.path || path.startsWith(HowToPlayRoute.path)) return BannerPlacement.none;
  if (path == '/game' || path.startsWith('/room/') || path == PuzzleRoute.path) return BannerPlacement.bottom;
  return BannerPlacement.top;
}

/// The screen on top, including one pushed over a tab (`/game` over `/home`). `uri` only names the base location.
String currentLocation(RouteMatchList matches) => matches.isEmpty ? '' : matches.last.matchedLocation;
