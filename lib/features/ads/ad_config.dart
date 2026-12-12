import 'package:flutter/foundation.dart';

/// Which ad unit to request, per flavor. Hard-coded on purpose: only a prod release build can
/// request real ads. dev, staging and debug or profile prod builds always get Google's test units.
class AdConfig {
  const AdConfig({required this.interstitialUnitId, required this.bannerUnitId});

  final String interstitialUnitId;
  final String bannerUnitId;

  // Google's official sample units: interstitial, then adaptive banner.
  static const _androidTest = AdConfig(
    interstitialUnitId: 'ca-app-pub-3940256099942544/1033173712',
    bannerUnitId: 'ca-app-pub-3940256099942544/9214589741',
  );
  static const _iosTest = AdConfig(
    interstitialUnitId: 'ca-app-pub-3940256099942544/4411468910',
    bannerUnitId: 'ca-app-pub-3940256099942544/2435281174',
  );

  // suuuperXO's "Between matches" interstitials and "Bottom banner" units. Their native App IDs live in
  // android/app/build.gradle.kts and ios/Flutter/*-prod.xcconfig.
  static const _androidProd = AdConfig(
    interstitialUnitId: 'ca-app-pub-5540822569369217/1498483028',
    bannerUnitId: 'ca-app-pub-5540822569369217/1450894911',
  );
  static const _iosProd = AdConfig(
    interstitialUnitId: 'ca-app-pub-5540822569369217/3320324447',
    bannerUnitId: 'ca-app-pub-5540822569369217/2237683772',
  );

  /// `null` means ads are disabled (unknown flavor, unsupported platform).
  static AdConfig? forFlavor(String? flavor, TargetPlatform platform, {bool release = kReleaseMode}) {
    if (flavor != 'dev' && flavor != 'staging' && flavor != 'prod') return null;
    final real = flavor == 'prod' && release;
    return switch (platform) {
      TargetPlatform.android => real ? _androidProd : _androidTest,
      TargetPlatform.iOS => real ? _iosProd : _iosTest,
      _ => null,
    };
  }
}
