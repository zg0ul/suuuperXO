import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';

enum MatchOutcome { win, loss, draw }

/// A finished game from the player's own perspective. [bot] is null for same-device and online games.
class MatchSummary {
  final String matchId;
  final DateTime completedAt;
  final GameVariant variant;
  final TimeControl timeControl;
  final BotDifficulty? bot;
  final MatchOutcome outcome;
  final int moveCount;

  /// True for a private-room match against a friend.
  final bool online;

  const MatchSummary({
    required this.matchId,
    required this.completedAt,
    this.variant = GameVariant.classic,
    this.timeControl = const TimeControl.untimed(),
    required this.bot,
    required this.outcome,
    required this.moveCount,
    this.online = false,
  });

  Map<String, Object?> toJson() => {
    'matchId': matchId,
    'completedAt': completedAt.toIso8601String(),
    // Read by builds before variants existed, which know only these two names.
    'mode': timeControl.isTimed ? 'speed' : 'classic',
    'variant': variant.wire,
    'turnSeconds': timeControl.turnSeconds,
    'bot': bot?.name,
    'outcome': outcome.name,
    'moveCount': moveCount,
    'online': online,
  };

  /// Throws [FormatException] for an entry this build cannot read, such as a newer app's variant.
  factory MatchSummary.fromJson(Map<String, Object?> json) => MatchSummary(
    matchId: json['matchId']! as String,
    completedAt: DateTime.parse(json['completedAt']! as String),
    variant: GameVariant.fromWire(json['variant']) ?? (throw FormatException('Unknown variant ${json['variant']}')),
    // Entries from before variants store only `mode`: Speed was always 15 s a turn.
    timeControl: json.containsKey('turnSeconds')
        ? TimeControl.fromTurnSeconds(json['turnSeconds'] as int?)
        : (json['mode'] == 'speed' ? TimeControl.speed : const TimeControl.untimed()),
    bot: json['bot'] == null ? null : BotDifficulty.values.byName(json['bot']! as String),
    outcome: MatchOutcome.values.byName(json['outcome']! as String),
    moveCount: json['moveCount']! as int,
    online: json['online'] as bool? ?? false, // absent in entries stored before online stats
  );
}
