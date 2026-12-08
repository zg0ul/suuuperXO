/// Pure frequency-cap rule: at most one interstitial per [minMatches] finished matches
/// and at least [minGap] since the last one. Never shown before the first cap is reached.
class InterstitialPolicy {
  const InterstitialPolicy({this.minMatches = 3, this.minGap = const Duration(minutes: 10)});

  final int minMatches;
  final Duration minGap;

  bool shouldShow({
    required int matchesSinceLastAd,
    required DateTime? lastShown,
    required DateTime now,
    required bool adsRemoved,
  }) {
    if (adsRemoved) return false;
    if (matchesSinceLastAd < minMatches) return false;
    return lastShown == null || now.difference(lastShown) >= minGap;
  }
}
