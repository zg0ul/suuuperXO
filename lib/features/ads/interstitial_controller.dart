import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/application/ad_revenue_reporter.dart';
import 'package:suuuperxo/features/ads/interstitial_policy.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';

/// Single source for "ads are removed": the player owns Remove Ads or the Supporter Pack. False until the
/// store has answered, so anything that starts ads waits for that first (see [InterstitialController.start]).
final adsRemovedProvider = Provider<bool>((ref) => ref.watch(storeEntitlementsProvider).contains(StoreIds.noAds));

final adGatewayProvider = Provider<AdGateway>(
  (ref) => AdMobGateway(onInterstitialPaid: ref.watch(adRevenueReporterProvider(AdPlacement.matchBreak))),
);
final adConfigProvider = Provider<AdConfig?>((ref) => AdConfig.forFlavor(appFlavor, defaultTargetPlatform));
final adClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// True once ads have started in this session. `main.dart` reports every screen change; ads start on a menu, once the
/// player has finished a match, so a new player meets the game before the consent form and the tracking prompt.
final adsStartedProvider = NotifierProvider<AdsStartedNotifier, bool>(AdsStartedNotifier.new);

class AdsStartedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Call on every screen change. Until ads have started, each menu is another chance to start them.
  Future<void> onScreen({required bool menu}) async {
    final controller = ref.read(interstitialControllerProvider)..onMenu = menu;
    if (menu && !state && await controller.start() && ref.mounted) state = true;
  }
}

/// Whether banners may load: ads have started, consent allows them and they are not removed.
/// Invalidate it after the player changes their ad privacy choices. It watches [adsRemovedProvider] itself:
/// the controller reads that lazily (rebuilding it would reset its match counters), so a purchase would otherwise
/// leave the banner up until a restart.
final bannerAdsReadyProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(adsRemovedProvider) || !ref.watch(adsStartedProvider)) return false;
  return ref.watch(interstitialControllerProvider).adsAllowed;
});

final bannerUnitIdProvider = Provider<String?>((ref) => ref.watch(adConfigProvider)?.bannerUnitId);

/// Settings shows its "Ad privacy choices" row only when this is true.
final adPrivacyOptionsRequiredProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(adsRemovedProvider) || !ref.watch(adsStartedProvider)) return false;
  return ref.watch(interstitialControllerProvider).privacyOptionsRequired();
});

final interstitialControllerProvider = Provider<InterstitialController>(
  (ref) => InterstitialController(
    gateway: ref.watch(adGatewayProvider),
    config: ref.watch(adConfigProvider),
    ownershipKnown: () => ref.read(storeEntitlementsProvider.notifier).ready,
    adsRemoved: () => ref.read(adsRemovedProvider),
    now: ref.watch(adClockProvider),
    onShown: ref.watch(appAnalyticsProvider).adShown,
  ),
);

/// Shows an interstitial only at natural breaks, under [InterstitialPolicy].
/// Counters are in-memory: they reset on app restart (a fresh launch never opens with an ad). Only the fact that a match
/// was ever finished is saved.
/// Every failure is swallowed; ads are never allowed to break gameplay.
class InterstitialController {
  InterstitialController({
    required this.gateway,
    required this.config,
    required this.ownershipKnown,
    required this.adsRemoved,
    required this.now,
    this.onShown,
    this.policy = const InterstitialPolicy(),
  });

  final AdGateway gateway;
  final AdConfig? config;

  /// True once [adsRemoved] can be trusted; false when ownership could not be read. Until it is true a paying player
  /// looks like one who has not paid.
  final Future<bool> Function() ownershipKnown;
  final bool Function() adsRemoved;
  final DateTime Function() now;

  /// Called after an interstitial was shown.
  final void Function()? onShown;
  final InterstitialPolicy policy;

  /// Match history can't answer this: it leaves out two-player games on one phone.
  static const matchFinishedKey = 'ads.match_finished';

  /// Whether a menu is on screen: the only place the consent form and the tracking prompt may open.
  bool onMenu = false;

  int _matchesSinceLastAd = 0;
  DateTime? _lastShown;
  LoadedInterstitial? _ready;
  bool _enabled = false;
  bool _loading = false;
  Future<void>? _inFlight;
  bool _started = false;
  Future<bool>? _starting;

  /// Consent + SDK init + first preload, once per session. Returns false when it is not time yet: no match finished, no
  /// menu on screen, ownership unknown or ads removed. Nothing is shown or remembered then, so a later call can still
  /// start ads. Safe to call unawaited; never throws.
  Future<bool> start() => _starting ??= _start().whenComplete(() => _starting = null);

  Future<bool> _start() async {
    if (_started) return true;
    try {
      if (!await _matchEverFinished() || !await ownershipKnown() || !_mayStart()) return false;
      if (config == null) {
        debugPrint('Ads: disabled for flavor "$appFlavor" (no ad unit ids configured).');
        return _started = true;
      }
      final result = await gateway.initialize(mayStart: _mayStart);
      if (result == AdStart.postponed) return false;
      _started = true;
      _enabled = result == AdStart.allowed;
      // Not awaited: the banner and the privacy row in Settings must not wait for an interstitial to download.
      if (_enabled) unawaited(_preload());
    } catch (e) {
      debugPrint('Ads: start failed: $e');
    }
    return _started;
  }

  bool _mayStart() => onMenu && !adsRemoved();

  Future<bool> _matchEverFinished() async =>
      _matchesSinceLastAd > 0 || ((await SharedPreferences.getInstance()).getBool(matchFinishedKey) ?? false);

  /// Consent allows ad requests and the player has not removed ads. Meaningful once [start] has succeeded.
  bool get adsAllowed => config != null && _enabled && !adsRemoved();

  /// Whether Settings must offer a way to change ad consent. False when ads are off for this build.
  Future<bool> privacyOptionsRequired() async {
    if (config == null || adsRemoved()) return false;
    try {
      return await gateway.privacyOptionsRequired();
    } catch (e) {
      debugPrint('Ads: privacy options status failed: $e');
      return false;
    }
  }

  /// Reopens the consent choices, then follows them. A preloaded ad was requested under the old
  /// choices, so it is dropped either way.
  Future<void> showPrivacyOptions() async {
    if (config == null) return;
    try {
      _enabled = await gateway.showPrivacyOptions();
    } catch (e) {
      debugPrint('Ads: privacy options failed: $e');
      _enabled = false;
    }
    _ready = null;
    if (_enabled) await _preload();
  }

  /// Call once each time a match finishes.
  void onMatchFinished() {
    _matchesSinceLastAd++;
    unawaited(_rememberMatch());
  }

  Future<void> _rememberMatch() async {
    try {
      await (await SharedPreferences.getInstance()).setBool(matchFinishedKey, true);
    } catch (e) {
      debugPrint('Ads: could not remember the finished match: $e');
    }
  }

  /// Call at a natural break (player leaves the result or starts the next match). Never mid-match.
  /// Concurrent callers (a double-tap) await the same ad instead of slipping past it.
  Future<void> maybeShowAtBreak() => _inFlight ??= _showAtBreak().whenComplete(() => _inFlight = null);

  Future<void> _showAtBreak() async {
    final ad = _ready;
    if (!_enabled || adsRemoved()) return;
    if (ad == null) {
      // A failed or expired preload is retried at the next break instead of disabling ads for the session.
      unawaited(_preload());
      return;
    }
    if (!policy.shouldShow(
      matchesSinceLastAd: _matchesSinceLastAd,
      lastShown: _lastShown,
      now: now(),
      adsRemoved: adsRemoved(),
    )) {
      return;
    }
    _ready = null;
    try {
      await ad.show();
      onShown?.call();
    } catch (e) {
      debugPrint('Ads: show failed: $e');
    } finally {
      _matchesSinceLastAd = 0;
      _lastShown = now();
    }
    unawaited(_preload());
  }

  Future<void> _preload() async {
    final cfg = config;
    if (cfg == null || adsRemoved() || _loading || _ready != null) return;
    _loading = true;
    try {
      _ready = await gateway.loadInterstitial(cfg.interstitialUnitId);
    } catch (e) {
      debugPrint('Ads: preload failed: $e');
    } finally {
      _loading = false;
    }
  }
}
