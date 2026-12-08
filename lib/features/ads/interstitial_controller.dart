import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_policy.dart';

/// Single source for the future "Remove Ads" purchase. Always false until that exists.
final adsRemovedProvider = Provider<bool>((ref) => false);

final adGatewayProvider = Provider<AdGateway>((ref) => AdMobGateway());
final adConfigProvider = Provider<AdConfig?>((ref) => AdConfig.forFlavor(appFlavor, defaultTargetPlatform));
final adClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final interstitialControllerProvider = Provider<InterstitialController>(
  (ref) => InterstitialController(
    gateway: ref.watch(adGatewayProvider),
    config: ref.watch(adConfigProvider),
    adsRemoved: () => ref.read(adsRemovedProvider),
    now: ref.watch(adClockProvider),
  ),
);

/// Shows an interstitial only at natural breaks, under [InterstitialPolicy].
/// Counters are in-memory: they reset on app restart (a fresh launch never opens with an ad).
/// Every failure is swallowed; ads are never allowed to break gameplay.
class InterstitialController {
  InterstitialController({
    required this.gateway,
    required this.config,
    required this.adsRemoved,
    required this.now,
    this.policy = const InterstitialPolicy(),
  });

  final AdGateway gateway;
  final AdConfig? config;
  final bool Function() adsRemoved;
  final DateTime Function() now;
  final InterstitialPolicy policy;

  int _matchesSinceLastAd = 0;
  DateTime? _lastShown;
  LoadedInterstitial? _ready;
  bool _enabled = false;
  bool _loading = false;
  Future<void>? _inFlight;

  /// Consent + SDK init + first preload. Safe to call unawaited; never throws.
  Future<void> init() async {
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

  /// Call once each time a match finishes.
  void onMatchFinished() => _matchesSinceLastAd++;

  /// Call at a natural break (player leaves the result or starts the next match). Never mid-match.
  /// Concurrent callers (a double-tap) await the same ad instead of slipping past it.
  Future<void> maybeShowAtBreak() => _inFlight ??= _showAtBreak().whenComplete(() => _inFlight = null);

  Future<void> _showAtBreak() async {
    final ad = _ready;
    if (!_enabled) return;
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
    if (cfg == null || _loading || _ready != null) return;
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
