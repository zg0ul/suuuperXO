import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/app/banner_placement.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';

void main() {
  test('the banner sits on top on menus, at the bottom in a match, and is off in onboarding', () {
    expect(bannerPlacementFor('/splash'), BannerPlacement.none);
    for (final menu in ['/home', '/stats', '/modes', '/locker', '/settings', '/setup', '/play-together', '/locker/x']) {
      expect(bannerPlacementFor(menu), BannerPlacement.top, reason: menu);
    }
    expect(bannerPlacementFor('/game'), BannerPlacement.bottom);
    expect(bannerPlacementFor('/room/abc123'), BannerPlacement.bottom);
  });
}
