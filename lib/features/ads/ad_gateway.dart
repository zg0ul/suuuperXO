import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A loaded interstitial. [show] completes when the ad is dismissed or fails to show.
abstract interface class LoadedInterstitial {
  Future<void> show();
}

/// Thin seam over the AdMob plugin so everything above it is testable without a platform.
abstract interface class AdGateway {
  /// Runs UMP consent, then initializes the SDK. Returns false if ads may not be requested.
  Future<bool> initialize();

  /// Returns null on load failure.
  Future<LoadedInterstitial?> loadInterstitial(String unitId);

  /// Whether the consent message requires a way to change choices later (for example in the EEA and UK).
  Future<bool> privacyOptionsRequired();

  /// Shows the consent choices again. Returns whether ads may still be requested afterwards.
  Future<bool> showPrivacyOptions();
}

class AdMobGateway implements AdGateway {
  @override
  Future<bool> initialize() async {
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
      final shown = Completer<void>();
      await ConsentForm.loadAndShowConsentFormIfRequired((_) => shown.complete());
      await shown.future;
      if (!await info.canRequestAds()) return false;
      await MobileAds.instance.initialize();
      return true;
    } catch (e) {
      debugPrint('Ads: consent/init failed, ads disabled: $e');
      return false;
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
        onAdLoaded: (ad) => done.complete(_Loaded(ad)),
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
