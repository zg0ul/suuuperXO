import 'package:flutter/foundation.dart';

/// Which ad unit to request, per flavor. Hard-coded on purpose: non-prod builds can never
/// serve real ads, and prod serves none until real unit ids exist.
class AdConfig {
  const AdConfig({required this.interstitialUnitId});

  final String interstitialUnitId;

  // Google's official sample interstitial units.
  static const _androidTest = 'ca-app-pub-3940256099942544/1033173712';
  static const _iosTest = 'ca-app-pub-3940256099942544/4411468910';

  /// `null` means ads are disabled (prod, unknown flavor, unsupported platform).
  static AdConfig? forFlavor(String? flavor, TargetPlatform platform) {
    if (flavor != 'dev' && flavor != 'staging') return null;
    return switch (platform) {
      TargetPlatform.android => const AdConfig(interstitialUnitId: _androidTest),
      TargetPlatform.iOS => const AdConfig(interstitialUnitId: _iosTest),
      _ => null,
    };
  }
}
