import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/features/ads/application/ad_revenue_reporter.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/banner_insets.dart';

export 'package:suuuperxo/features/ads/presentation/widgets/banner_insets.dart' show BannerPlacement;

/// Lays one standard 320×50 banner over the top or bottom of [child] for the whole app, so it survives navigation
/// instead of reloading on every screen. Each page keeps clear of it by itself (`BannerSpace` in `app/`).
///
/// Nothing is reserved until an ad has loaded, and a failure leaves the layout untouched:
/// ads never block or break a match. It also steps aside while the keyboard is open.
class AdBannerFrame extends HookConsumerWidget {
  const AdBannerFrame({super.key, required this.placement, required this.child});

  final BannerPlacement placement;
  final Widget child;

  static const _retryAfter = Duration(minutes: 1);

  /// How long a page takes to slide in on iOS, the slower of the two platforms.
  static const _pageTransition = Duration(milliseconds: 500);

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
    final showing = ready && ad != null && !keyboardOpen;
    // Changing edges, the banner waits out the page transition: it must not land on the page being left, where a
    // finger may be about to tap.
    final settled = useState(placement);
    useEffect(() {
      if (settled.value == placement) return null;
      return Timer(_pageTransition, () => settled.value = placement).cancel;
    }, [placement]);

    final media = MediaQuery.of(context);
    final strip = showing ? bannerStrip(placement, media.padding) : EdgeInsets.zero;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Pages read [BannerInsets]. The padding is for what opens over them, such as bottom sheets.
        MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(
              top: strip.top > 0 ? strip.top : null,
              bottom: strip.bottom > 0 ? strip.bottom : null,
            ),
          ),
          child: BannerInsets(showing: showing, safeArea: media.padding, child: child),
        ),
        if (showing && placement != BannerPlacement.none)
          Positioned(
            left: 0,
            right: 0,
            top: placement == BannerPlacement.top ? media.padding.top + AppSpacing.s4 : null,
            bottom: placement == BannerPlacement.bottom ? media.padding.bottom + AppSpacing.s8 : null,
            child: Offstage(
              offstage: settled.value != placement,
              // The ad keeps its own 320×50 size.
              child: Center(
                heightFactor: 1,
                child: SizedBox(
                  width: ad.size.width.toDouble(),
                  height: ad.size.height.toDouble(),
                  child: AdWidget(ad: ad),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
