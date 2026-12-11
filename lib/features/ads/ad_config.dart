import 'package:flutter/foundation.dart';

/// Which ad unit to request, per flavor. Hard-coded on purpose: only a prod release build can
/// request real ads. dev, staging and debug or profile prod builds always get Google's test units.
class AdConfig {
  const AdConfig({required this.interstitialUnitId});

  final String interstitialUnitId;

  // Google's official sample interstitial units.
  static const _androidTest = 'ca-app-pub-3940256099942544/1033173712';
  static const _iosTest = 'ca-app-pub-3940256099942544/4411468910';

  // suuuperXO's "Between matches" interstitials. Their native App IDs live in
  // android/app/build.gradle.kts and ios/Flutter/*-prod.xcconfig.
  static const _androidProd = 'ca-app-pub-5540822569369217/1498483028';
  static const _iosProd = 'ca-app-pub-5540822569369217/3320324447';

  /// `null` means ads are disabled (unknown flavor, unsupported platform).
  static AdConfig? forFlavor(String? flavor, TargetPlatform platform, {bool release = kReleaseMode}) {
    if (flavor != 'dev' && flavor != 'staging' && flavor != 'prod') return null;
    final real = flavor == 'prod' && release;
    return switch (platform) {
      TargetPlatform.android => AdConfig(interstitialUnitId: real ? _androidProd : _androidTest),
      TargetPlatform.iOS => AdConfig(interstitialUnitId: real ? _iosProd : _iosTest),
      _ => null,
    };
  }
}
