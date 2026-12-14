/// SplitMix64, written out here so the generator's numbers depend on this file alone.
///
/// `dart:math`'s `Random` makes no promise to give the same numbers in a later SDK, and a change there would quietly
/// give phones on different app versions different puzzles. Native 64-bit integers only: `*` and `+` wrap.
class PuzzleRandom {
  PuzzleRandom(int seed) : _state = seed;

  int _state;

  /// The next 64 random bits, as a signed integer.
  int next() {
    var z = _state += 0x9E3779B97F4A7C15;
    z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9;
    z = (z ^ (z >>> 27)) * 0x94D049BB133111EB;
    return z ^ (z >>> 31);
  }

  /// A number from 0 to [max] - 1, from the top 32 bits ([max] at most 2^31).
  int nextInt(int max) => ((next() >>> 32) * max) >>> 32;

  /// A number from 0 up to, not including, 1, from the top 53 bits.
  double nextDouble() => (next() >>> 11) / _twoTo53;

  static const _twoTo53 = 9007199254740992; // 2^53
}
