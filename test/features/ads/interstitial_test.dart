import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/interstitial_policy.dart';

class _Ad implements LoadedInterstitial {
  int shown = 0;
  @override
  Future<void> show() async => shown++;
}

class _Gateway implements AdGateway {
  _Gateway({this.canRequest = true, this.failFirstLoads = 0});
  bool canRequest;
  bool optionsRequired = true;
  int optionsShown = 0;
  int failFirstLoads;
  int attempts = 0;
  final ads = <_Ad>[];
  int get loads => ads.length;
  @override
  Future<AdStart> initialize({required bool Function() mayStart}) async =>
      canRequest ? AdStart.allowed : AdStart.refused;
  @override
  Future<LoadedInterstitial?> loadInterstitial(String unitId) async {
    attempts++;
    if (failFirstLoads > 0) {
      failFirstLoads--;
      return null;
    }
    final ad = _Ad();
    ads.add(ad);
    return ad;
  }

  @override
  Future<bool> privacyOptionsRequired() async => optionsRequired;

  @override
  Future<bool> showPrivacyOptions() async {
    optionsShown++;
    return canRequest;
  }
}

void main() {
  final t0 = DateTime(2026, 1, 1, 12);
  const policy = InterstitialPolicy();
  bool show(int n, DateTime? last, DateTime now, {bool removed = false}) =>
      policy.shouldShow(matchesSinceLastAd: n, lastShown: last, now: now, adsRemoved: removed);

  group('InterstitialPolicy', () {
    test('never before 3 matches', () {
      expect(show(0, null, t0), isFalse);
      expect(show(2, null, t0), isFalse);
      expect(show(3, null, t0), isTrue);
    });
    test('10-minute gap since last ad', () {
      expect(show(3, t0, t0.add(const Duration(minutes: 9, seconds: 59))), isFalse);
      expect(show(3, t0, t0.add(const Duration(minutes: 10))), isTrue);
    });
    test('both rules required', () {
      expect(show(2, t0, t0.add(const Duration(hours: 1))), isFalse);
    });
    test('adsRemoved always blocks', () {
      expect(show(10, null, t0, removed: true), isFalse);
    });
  });

  group('AdConfig', () {
    test('dev and staging use test ids per platform', () {
      for (final f in ['dev', 'staging']) {
        expect(
          AdConfig.forFlavor(f, TargetPlatform.android)!.interstitialUnitId,
          'ca-app-pub-3940256099942544/1033173712',
        );
        expect(AdConfig.forFlavor(f, TargetPlatform.iOS)!.interstitialUnitId, 'ca-app-pub-3940256099942544/4411468910');
      }
    });
    test('dev and staging release builds still use test ids', () {
      for (final f in ['dev', 'staging']) {
        expect(
          AdConfig.forFlavor(f, TargetPlatform.android, release: true)!.interstitialUnitId,
          'ca-app-pub-3940256099942544/1033173712',
        );
      }
    });
    test('banners follow the same rule: real units only in a prod release build', () {
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.android, release: true)!.bannerUnitId,
        'ca-app-pub-5540822569369217/1450894911',
      );
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.iOS, release: true)!.bannerUnitId,
        'ca-app-pub-5540822569369217/2237683772',
      );
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.android, release: false)!.bannerUnitId,
        'ca-app-pub-3940256099942544/9214589741',
      );
      expect(
        AdConfig.forFlavor('staging', TargetPlatform.iOS, release: true)!.bannerUnitId,
        'ca-app-pub-3940256099942544/2435281174',
      );
    });
    test('only a prod release build requests the real units', () {
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.android, release: true)!.interstitialUnitId,
        'ca-app-pub-5540822569369217/1498483028',
      );
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.iOS, release: true)!.interstitialUnitId,
        'ca-app-pub-5540822569369217/3320324447',
      );
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.android, release: false)!.interstitialUnitId,
        'ca-app-pub-3940256099942544/1033173712',
      );
      expect(
        AdConfig.forFlavor('prod', TargetPlatform.iOS, release: false)!.interstitialUnitId,
        'ca-app-pub-3940256099942544/4411468910',
      );
    });
    test('unknown, null flavor and other platforms are disabled', () {
      expect(AdConfig.forFlavor('prod', TargetPlatform.macOS, release: true), isNull);
      expect(AdConfig.forFlavor('whatever', TargetPlatform.iOS), isNull);
      expect(AdConfig.forFlavor(null, TargetPlatform.android), isNull);
      expect(AdConfig.forFlavor('dev', TargetPlatform.macOS), isNull);
    });
  });

  group('InterstitialController', () {
    var clock = t0;
    var reported = 0;
    InterstitialController make(
      _Gateway g, {
      AdConfig? cfg = const AdConfig(interstitialUnitId: 'u', bannerUnitId: 'b'),
      bool removed = false,
    }) => InterstitialController(
      gateway: g,
      config: cfg,
      ownershipKnown: () async => true,
      adsRemoved: () => removed,
      now: () => clock,
      onShown: () => reported++,
    )..onMenu = true;
    void matches(InterstitialController c, int n) {
      for (var i = 0; i < n; i++) {
        c.onMatchFinished();
      }
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({InterstitialController.matchFinishedKey: true});
      clock = t0;
      reported = 0;
    });

    test('shows after 3 matches, reloads, then waits for cap and gap', () async {
      final g = _Gateway();
      final c = make(g);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 2);
      await c.maybeShowAtBreak();
      expect(g.ads[0].shown, 0);
      expect(reported, 0);
      matches(c, 1);
      await c.maybeShowAtBreak();
      expect(g.ads[0].shown, 1);
      expect(reported, 1); // analytics hears of each ad actually shown
      await Future<void>.delayed(Duration.zero);
      expect(g.loads, 2); // reloaded after dismiss
      matches(c, 3);
      await c.maybeShowAtBreak();
      expect(g.ads[1].shown, 0); // gap not elapsed
      clock = t0.add(const Duration(minutes: 10));
      await c.maybeShowAtBreak();
      expect(g.ads[1].shown, 1);
    });

    test('a failed preload is retried at the next break', () async {
      final g = _Gateway(failFirstLoads: 1);
      final c = make(g);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 3);
      await c.maybeShowAtBreak(); // nothing loaded yet: triggers a retry instead of showing
      await Future<void>.delayed(Duration.zero);
      expect(g.attempts, 2);
      await c.maybeShowAtBreak();
      expect(g.ads.first.shown, 1);
    });

    test('a double-tap awaits the same ad instead of slipping past it', () async {
      final g = _Gateway();
      final c = make(g);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 3);
      final first = c.maybeShowAtBreak();
      final second = c.maybeShowAtBreak();
      expect(identical(first, second), isTrue);
      await Future.wait([first, second]);
      expect(g.ads.first.shown, 1);
    });

    test('disabled config never loads', () async {
      final g = _Gateway();
      final c = make(g, cfg: null);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 5);
      await c.maybeShowAtBreak();
      expect(g.loads, 0);
    });

    test('no consent means no ads', () async {
      final g = _Gateway(canRequest: false);
      final c = make(g);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 3);
      await c.maybeShowAtBreak();
      expect(g.loads, 0);
    });

    test('adsRemoved blocks showing, and never starts AdMob', () async {
      final g = _Gateway();
      final c = make(g, removed: true);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      matches(c, 3);
      await c.maybeShowAtBreak();
      expect(g.loads, 0);
    });

    test('buying Remove Ads stops interstitial requests, even after a failed first load', () async {
      final g = _Gateway(failFirstLoads: 1);
      var removed = false;
      final c = InterstitialController(
        gateway: g,
        config: const AdConfig(interstitialUnitId: 'u', bannerUnitId: 'b'),
        ownershipKnown: () async => true,
        adsRemoved: () => removed,
        now: () => clock,
      )..onMenu = true;
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      expect(g.attempts, 1, reason: 'the first load found no ad');

      removed = true; // the purchase
      matches(c, 3);
      await c.maybeShowAtBreak();
      await c.maybeShowAtBreak();
      await Future<void>.delayed(Duration.zero);
      expect(g.attempts, 1, reason: 'a player who removed ads must cost no more ad requests');
    });

    test('banners are allowed only after consent, and never once ads are removed', () async {
      final allowed = make(_Gateway());
      expect(allowed.adsAllowed, isFalse, reason: 'nothing before consent and setup finish');
      await allowed.start();
      expect(allowed.adsAllowed, isTrue);

      final refused = make(_Gateway(canRequest: false));
      await refused.start();
      expect(refused.adsAllowed, isFalse);

      final removed = make(_Gateway(), removed: true);
      await removed.start();
      expect(removed.adsAllowed, isFalse);

      final off = make(_Gateway(), cfg: null);
      await off.start();
      expect(off.adsAllowed, isFalse);
    });

    test('without ads the privacy choices are never offered', () async {
      final g = _Gateway();
      final c = make(g, cfg: null);
      expect(await c.privacyOptionsRequired(), isFalse);
      await c.showPrivacyOptions();
      expect(g.optionsShown, 0);
    });

    test('the privacy choices are offered when the consent message requires them', () async {
      final g = _Gateway();
      expect(await make(g).privacyOptionsRequired(), isTrue);
      g.optionsRequired = false;
      expect(await make(g).privacyOptionsRequired(), isFalse);
    });

    test('withdrawing consent stops ads, and granting it again brings them back', () async {
      final g = _Gateway();
      final c = make(g);
      await c.start();
      await pumpEventQueue(); // the first ad downloads on its own
      g.canRequest = false;
      await c.showPrivacyOptions();
      matches(c, 3);
      await c.maybeShowAtBreak();
      expect(g.ads.every((ad) => ad.shown == 0), isTrue);

      g.canRequest = true;
      await c.showPrivacyOptions();
      await c.maybeShowAtBreak();
      expect(g.ads[0].shown, 0, reason: 'the ad loaded under the old choices is dropped');
      expect(g.ads[1].shown, 1);
    });
  });
}
