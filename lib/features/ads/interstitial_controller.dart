import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_policy.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';

/// Single source for "ads are removed": the player owns Remove Ads or the Supporter Pack. False until the
/// store has answered, so anything that starts ads waits for that first (see [InterstitialController.init]).
final adsRemovedProvider = Provider<bool>((ref) => ref.watch(storeEntitlementsProvider).contains(StoreIds.noAds));

final adGatewayProvider = Provider<AdGateway>((ref) => AdMobGateway());
final adConfigProvider = Provider<AdConfig?>((ref) => AdConfig.forFlavor(appFlavor, defaultTargetPlatform));
final adClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Whether banners may load: consent and SDK setup are done, ads are allowed and not removed.
/// Invalidate it after the player changes their ad privacy choices. It watches [adsRemovedProvider] itself:
/// the controller reads that lazily (rebuilding it would reset its match counters), so a purchase would otherwise
/// leave the banner up until a restart.
final bannerAdsReadyProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(adsRemovedProvider)) return false;
  final controller = ref.watch(interstitialControllerProvider);
  await controller.init();
  return controller.adsAllowed;
});

final bannerUnitIdProvider = Provider<String?>((ref) => ref.watch(adConfigProvider)?.bannerUnitId);

/// Settings shows its "Ad privacy choices" row only when this is true.
final adPrivacyOptionsRequiredProvider = FutureProvider<bool>((ref) async {
  if (ref.watch(adsRemovedProvider)) return false;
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
/// Counters are in-memory: they reset on app restart (a fresh launch never opens with an ad).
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

  int _matchesSinceLastAd = 0;
  DateTime? _lastShown;
  LoadedInterstitial? _ready;
  bool _enabled = false;
  bool _loading = false;
  Future<void>? _inFlight;
  Future<void>? _initialized;

  /// Consent + SDK init + first preload. Safe to call unawaited; never throws. A player who has removed ads never
  /// sees the consent form or the tracking prompt: nothing is initialized, and nothing is remembered, so ads still
  /// start later if the purchase is revoked.
  Future<void> init() async {
    if (!await ownershipKnown() || adsRemoved()) return;
    await (_initialized ??= _init());
  }

  Future<void> _init() async {
    if (config == null) {
      debugPrint('Ads: disabled for flavor "$appFlavor" (no ad unit ids configured).');
      return;
    }
    try {
      _enabled = await gateway.initialize();
      if (_enabled) await _preload();
    } catch (e) {
      debugPrint('Ads: init failed: $e');
    }
  }

  /// Consent allows ad requests and the player has not removed ads. Meaningful once [init] completes.
  bool get adsAllowed => config != null && _enabled && !adsRemoved();

  /// Whether Settings must offer a way to change ad consent. False when ads are off for this build.
  Future<bool> privacyOptionsRequired() async {
    if (config == null) return false;
    await init();
    if (adsRemoved()) return false;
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
    await init();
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
  void onMatchFinished() => _matchesSinceLastAd++;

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
