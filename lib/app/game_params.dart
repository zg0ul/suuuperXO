import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

class SetupParams {
  final GameMode mode;
  final bool vsBot;

  const SetupParams({required this.mode, this.vsBot = false});
}

class GameParams {
  final String? p1Name;
  final String? p2Name;
  final GameMode mode;
  final bool vsBot;
  final BotDifficulty difficulty;

  const GameParams({
    this.p1Name,
    this.p2Name,
    this.mode = GameMode.classic,
    this.vsBot = false,
    this.difficulty = BotDifficulty.medium,
  });
}
