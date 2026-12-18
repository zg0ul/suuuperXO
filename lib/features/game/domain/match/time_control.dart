/// How long a player may take per move. Independent of the [GameVariant]: any variant can be played with any clock.
class TimeControl {
  const TimeControl._(this.turnSeconds);

  const TimeControl.untimed() : turnSeconds = null;

  /// Seconds per move; the player to move loses when it runs out.
  factory TimeControl.perTurn(int seconds) {
    if (!supportedTurnSeconds.contains(seconds)) throw ArgumentError.value(seconds, 'seconds');
    return TimeControl._(seconds);
  }

  /// From a room's or result's `turnSeconds`. Null is untimed.
  factory TimeControl.fromTurnSeconds(int? seconds) =>
      seconds == null ? const TimeControl.untimed() : TimeControl.perTurn(seconds);

  /// The clocks a room accepts (`turnSeconds` on the server).
  static const supportedTurnSeconds = {15, 30, 60};

  /// The Speed clock offered in local and new online matches.
  static const speed = TimeControl._(15);

  final int? turnSeconds;

  bool get isTimed => turnSeconds != null;

  /// Stable id for analytics and storage: `untimed` or `turn_15`.
  String get wire => turnSeconds == null ? 'untimed' : 'turn_$turnSeconds';

  @override
  bool operator ==(Object other) => other is TimeControl && other.turnSeconds == turnSeconds;

  @override
  int get hashCode => turnSeconds.hashCode;

  @override
  String toString() => 'TimeControl($wire)';
}
