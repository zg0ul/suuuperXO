import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/ads/application/ad_revenue_reporter.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';

/// Where the app-wide banner sits: at the top on menus, at the bottom in a match, nowhere in onboarding.
enum BannerPlacement { none, top, bottom }

/// Puts one standard 320×50 banner above or below [child] for the whole app, so it survives navigation
/// instead of reloading on every screen. The banner takes over that edge's safe-area inset while it shows.
///
/// Nothing is reserved until an ad has loaded, and a failure leaves the layout untouched:
/// ads never block or break a match. It also steps aside while the keyboard is open.
class AdBannerFrame extends HookConsumerWidget {
  const AdBannerFrame({super.key, required this.placement, required this.child, this.color = AppTheme.canvas});

  final BannerPlacement placement;
  final Widget child;

  /// The strip around the ad. Under a match it takes the board theme's screen colour, so it reads as part of it.
  final Color color;

  static const _retryAfter = Duration(minutes: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(bannerAdsReadyProvider).value ?? false;
    final unitId = ref.watch(bannerUnitIdProvider);
    final attempt = useState(0);
    // An ad shows only while it matches both the inputs it was loaded for and the ad the running effect owns.
    // The request check hides it in the same build that changes the unit id or retries (cleanup runs after that
    // build); [live] hides it once cleanup disposed it, including when ads are removed and later allowed again with
    // the same inputs. Neither touches state during cleanup.
    final request = (unitId: unitId, attempt: attempt.value);
    final live = useRef<BannerAd?>(null);
    final loaded = useState<({BannerAd ad, Object request})?>(null);

    useEffect(() {
      if (!ready || unitId == null) return null;
      var active = true;
      BannerAd? ad;
      Timer? retry;
      unawaited(() async {
        ad = BannerAd(
          adUnitId: unitId,
          size: AdSize.banner,
          request: const AdRequest(),
          listener: BannerAdListener(
            onPaidEvent: ref.read(adRevenueReporterProvider(AdPlacement.banner)),
            onAdLoaded: (_) {
              if (active) loaded.value = (ad: ad!, request: request);
            },
            onAdFailedToLoad: (failed, error) {
              debugPrint(error.toString());
              unawaited(failed.dispose());
              ad = null;
              if (active) retry = Timer(_retryAfter, () => attempt.value++);
            },
          ),
        );
        live.value = ad;
        await ad!.load();
      }());
      return () {
        active = false;
        live.value = null;
        retry?.cancel();
        unawaited(ad?.dispose());
      };
    }, [ready, unitId, attempt.value]);

    final current = loaded.value;
    final ad = current != null && current.request == request && identical(current.ad, live.value) ? current.ad : null;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final showing = ready && ad != null && !keyboardOpen ? placement : BannerPlacement.none;
    // One key for the ad, so moving between top and bottom carries the same platform view along.
    final adKey = useMemoized(GlobalKey.new);

    Widget strip({required bool top}) => ColoredBox(
      color: color,
      child: SafeArea(
        top: top,
        bottom: !top,
        child: Padding(
          // On menus the ad sits under the status bar with a little air below it. In a match it floats
          // low with a wide gap above, clear of the board and buttons.
          padding: top
              ? const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s8)
              : const EdgeInsets.only(top: AppSpacing.s24, bottom: AppSpacing.s8),
          // The strip spans the screen in the app's colour; the ad keeps its own 320×50 size.
          child: Center(
            heightFactor: 1,
            child: SizedBox(
              key: adKey,
              width: ad!.size.width.toDouble(),
              height: ad.size.height.toDouble(),
              child: AdWidget(ad: ad),
            ),
          ),
        ),
      ),
    );

    // The screen is keyed, so it keeps its state (and the app's navigator) wherever the banner goes.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showing == BannerPlacement.top) strip(top: true),
        Expanded(
          key: const ValueKey(BannerPlacement),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: showing == BannerPlacement.top,
            removeBottom: showing == BannerPlacement.bottom,
            child: child,
          ),
        ),
        if (showing == BannerPlacement.bottom) strip(top: false),
      ],
    );
  }
}
