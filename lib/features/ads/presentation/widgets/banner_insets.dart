import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';

/// Where the app-wide banner sits: at the top on menus, at the bottom in a match, nowhere in onboarding.
enum BannerPlacement { none, top, bottom }

/// The room the banner takes on its edge, including the safe area there. On menus it sits under the status bar with a
/// little air below it. In a match it floats low with a wide gap above, clear of the board and buttons.
EdgeInsets bannerStrip(BannerPlacement placement, EdgeInsets safeArea) {
  final height = AdSize.banner.height.toDouble();
  return switch (placement) {
    BannerPlacement.none => EdgeInsets.zero,
    BannerPlacement.top => EdgeInsets.only(top: safeArea.top + AppSpacing.s4 + height + AppSpacing.s8),
    BannerPlacement.bottom => EdgeInsets.only(bottom: safeArea.bottom + AppSpacing.s8 + height + AppSpacing.s24),
  };
}

/// Tells the pages below [AdBannerFrame] whether a banner is showing, and the phone's own safe area.
class BannerInsets extends InheritedWidget {
  const BannerInsets({super.key, required this.showing, required this.safeArea, required super.child});

  final bool showing;
  final EdgeInsets safeArea;

  static BannerInsets? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BannerInsets>();

  @override
  bool updateShouldNotify(BannerInsets old) => showing != old.showing || safeArea != old.safeArea;
}
