import 'package:go_router/go_router.dart';
import 'package:suuuperxo/app/splash_route.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

/// The banner sits at the bottom in a match (offline game and online room), at the top on menus,
/// and stays off during onboarding.
BannerPlacement bannerPlacementFor(String path) {
  if (path == SplashRoute.path) return BannerPlacement.none;
  if (path == '/game' || path.startsWith('/room/')) return BannerPlacement.bottom;
  return BannerPlacement.top;
}

/// The screen on top, including one pushed over a tab (`/game` over `/home`). `uri` only names the base location.
String currentLocation(RouteMatchList matches) => matches.isEmpty ? '' : matches.last.matchedLocation;
