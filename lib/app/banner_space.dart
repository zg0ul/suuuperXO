import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/banner_insets.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';

/// Keeps one page clear of the app-wide banner, on the edge where the banner sits while this page is on top.
///
/// Every page makes its own room. During a transition two pages are on screen, and the one being left must not move
/// because the next one has its banner on the other edge.
class BannerSpace extends ConsumerWidget {
  const BannerSpace({super.key, required this.placement, required this.child});

  final BannerPlacement placement;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banner = BannerInsets.maybeOf(context);
    final safeArea = banner?.safeArea ?? MediaQuery.paddingOf(context);
    final strip = banner?.showing ?? false ? bannerStrip(placement, safeArea) : EdgeInsets.zero;
    return ColoredBox(
      // Under a match the strip wears the board theme's screen colour, so it reads as part of it.
      color: placement == BannerPlacement.bottom ? ref.watch(equippedBoardThemeProvider).screen : AppTheme.canvas,
      child: Padding(
        padding: strip,
        child: MediaQuery(
          // The strip already covers the safe area on its edge.
          data: MediaQuery.of(context)
              .copyWith(padding: safeArea)
              .removePadding(removeTop: strip.top > 0, removeBottom: strip.bottom > 0),
          child: child,
        ),
      ),
    );
  }
}
