import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';

/// What the setup screen opens with: the variant and clock are already chosen; names and the bot level are not.
class SetupParams {
  final GameVariant variant;
  final TimeControl timeControl;
  final bool vsBot;

  const SetupParams({
    this.variant = GameVariant.classic,
    this.timeControl = const TimeControl.untimed(),
    this.vsBot = false,
  });
}

/// A local match as the game screen shows it.
class GameParams {
  final String? p1Name;
  final String? p2Name;
  final GameVariant variant;
  final TimeControl timeControl;
  final bool vsBot;
  final BotDifficulty difficulty;

  const GameParams({
    this.p1Name,
    this.p2Name,
    this.variant = GameVariant.classic,
    this.timeControl = const TimeControl.untimed(),
    this.vsBot = false,
    this.difficulty = BotDifficulty.medium,
  });
}

/// What the Play together screen opens with.
class PlayTogetherParams {
  final GameVariant variant;
  final TimeControl timeControl;

  const PlayTogetherParams({this.variant = GameVariant.classic, this.timeControl = const TimeControl.untimed()});
}
