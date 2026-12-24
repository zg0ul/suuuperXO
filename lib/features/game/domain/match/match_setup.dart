import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';

/// Who is on the other side of the board.
enum OpponentKind {
  /// Two people passing one phone.
  sameDevice,
  bot,

  /// A friend in a private room; the server decides every move.
  online,
}

/// Why the match is played. Only casual and private exist today; ranked would add its own rating and rewards.
enum MatchType {
  /// Local play: the bot or pass and play.
  casual,

  /// A private room with a friend.
  private,

  /// The coached practice game. It teaches, so it never counts in Stats or rewards.
  practice,
}

/// Everything that defines a match before the first move: the four choices are independent of each other.
class MatchSetup {
  const MatchSetup({
    this.variant = GameVariant.classic,
    this.timeControl = const TimeControl.untimed(),
    this.opponent = OpponentKind.sameDevice,
    this.matchType = MatchType.casual,
    this.bot,
  });

  final GameVariant variant;
  final TimeControl timeControl;
  final OpponentKind opponent;
  final MatchType matchType;

  /// Set only when [opponent] is the bot.
  final BotDifficulty? bot;

  MatchSetup copyWith({GameVariant? variant, TimeControl? timeControl}) => MatchSetup(
    variant: variant ?? this.variant,
    timeControl: timeControl ?? this.timeControl,
    opponent: opponent,
    matchType: matchType,
    bot: bot,
  );
}
