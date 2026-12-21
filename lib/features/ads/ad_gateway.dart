import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A loaded interstitial. [show] completes when the ad is dismissed or fails to show.
abstract interface class LoadedInterstitial {
  Future<void> show();
}

/// How starting ads ended. [postponed]: this turned out not to be the moment, so try again later.
enum AdStart { allowed, refused, postponed }

/// Thin seam over the AdMob plugin so everything above it is testable without a platform.
abstract interface class AdGateway {
  /// Runs UMP consent, then initializes the SDK. Both wait on the network, so [mayStart] is asked right before the form
  /// opens and before the SDK starts: the player may have started a match meanwhile.
  Future<AdStart> initialize({required bool Function() mayStart});

  /// Returns null on load failure.
  Future<LoadedInterstitial?> loadInterstitial(String unitId);

  /// Whether the consent message requires a way to change choices later (for example in the EEA and UK).
  Future<bool> privacyOptionsRequired();

  /// Shows the consent choices again. Returns whether ads may still be requested afterwards.
  Future<bool> showPrivacyOptions();
}

class AdMobGateway implements AdGateway {
  AdMobGateway({required this.onInterstitialPaid});

  final OnPaidEventCallback onInterstitialPaid;

  @override
  Future<AdStart> initialize({required bool Function() mayStart}) async {
    try {
      final info = ConsentInformation.instance;
      final updated = Completer<void>();
      info.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        updated.complete,
        (error) => updated.completeError(error.message),
      );
      try {
        await updated.future;
      } catch (e) {
        // Google's guidance: a failed update may still allow ads from previously stored consent.
        debugPrint('Ads: consent update failed: $e');
      }
      if (await info.getConsentStatus() == ConsentStatus.required && !await _askConsent(mayStart)) {
        return AdStart.postponed;
      }
      if (!await info.canRequestAds()) return AdStart.refused;
      // Also when nothing had to be asked: the first ad request waits for a menu too.
      if (!mayStart()) return AdStart.postponed;
      await MobileAds.instance.initialize();
      return AdStart.allowed;
    } catch (e) {
      debugPrint('Ads: consent/init failed, ads disabled: $e');
      return AdStart.refused;
    }
  }

  /// `loadAndShowConsentFormIfRequired` in two steps, with [mayStart] checked in between. False when it said no.
  /// A form that fails to load or show counts as asked: `canRequestAds` then decides.
  Future<bool> _askConsent(bool Function() mayStart) async {
    final loaded = Completer<ConsentForm?>();
    ConsentForm.loadConsentForm(loaded.complete, (error) {
      debugPrint('Ads: consent form failed to load: ${error.message}');
      loaded.complete(null);
    });
    final form = await loaded.future;
    if (form == null) return true;
    try {
      if (!mayStart()) return false;
      final closed = Completer<void>();
      form.show((error) {
        if (error != null) debugPrint('Ads: consent form failed: ${error.message}');
        closed.complete();
      });
      await closed.future;
      return true;
    } finally {
      unawaited(form.dispose());
    }
  }

  @override
  Future<bool> privacyOptionsRequired() async {
    try {
      final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      debugPrint('Ads: privacy options status failed: $e');
      return false;
    }
  }

  @override
  Future<bool> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Ads: privacy options form failed: ${error.message}');
      });
      if (!await ConsentInformation.instance.canRequestAds()) return false;
      await MobileAds.instance.initialize();
      return true;
    } catch (e) {
      debugPrint('Ads: privacy options failed: $e');
      return false;
    }
  }

  @override
  Future<LoadedInterstitial?> loadInterstitial(String unitId) async {
    final done = Completer<LoadedInterstitial?>();
    await InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => done.complete(_Loaded(ad..onPaidEvent = onInterstitialPaid)),
        onAdFailedToLoad: (e) {
          debugPrint('Ads: interstitial load failed: ${e.message}');
          done.complete(null);
        },
      ),
    );
    return done.future;
  }
}

class _Loaded implements LoadedInterstitial {
  _Loaded(this._ad);
  final InterstitialAd _ad;

  @override
  Future<void> show() {
    final done = Completer<void>();
    _ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        if (!done.isCompleted) done.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        debugPrint('Ads: interstitial show failed: ${e.message}');
        unawaited(ad.dispose());
        if (!done.isCompleted) done.complete();
      },
    );
    unawaited(
      _ad.show().catchError((Object e) {
        debugPrint('Ads: interstitial show threw: $e');
        if (!done.isCompleted) done.complete();
      }),
    );
    return done.future;
  }
}
