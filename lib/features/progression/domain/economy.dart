import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';

/// Every number in the reward economy, in one place. docs/progression.md explains the choices; change both together.
///
/// Classic and Reset Rush pay the same, so comparing the variants in analytics is not skewed by rewards.
abstract final class Economy {
  /// A pass-and-play game: two people on one phone could farm anything bigger, so no coins.
  static const sameDeviceXp = 10;

  /// Against the bot, before the difficulty multiplier.
  static const botXp = (win: 30, draw: 18, loss: 12);
  static const botCoins = (win: 10, draw: 5, loss: 2);

  /// A private room with a friend, decided by the server.
  static const onlineXp = (win: 40, draw: 24, loss: 16);
  static const onlineCoins = (win: 12, draw: 6, loss: 3);

  /// A match with fewer moves earns nothing: it ended by resignation or timeout before it was a game. A real board
  /// win needs at least 17 moves.
  static const minMoves = 10;

  /// Coins are paid for the first matches of each local day only; XP keeps flowing.
  static const coinMatchesPerDay = 15;

  /// Today's puzzle without a hint, today's with a hint, and an earlier day's.
  static const puzzleToday = (xp: 25, coins: 8);
  static const puzzleTodayHinted = (xp: 10, coins: 0);
  static const puzzlePastDay = (xp: 5, coins: 0);

  /// Coin prices of Locker items, by rarity.
  static const priceCommon = 150;
  static const priceRare = 400;
  static const priceEpic = 900;
  static const priceLegendary = 2000;

  /// The rewarded-ad coin doubler is designed but switched off: no ad is loaded and nothing is shown.
  static const rewardedDoublerEnabled = false;

  static double botMultiplier(BotDifficulty difficulty) => switch (difficulty) {
    BotDifficulty.easy => 0.5,
    BotDifficulty.medium => 1.0,
    BotDifficulty.hard => 1.3,
    BotDifficulty.impossible => 1.6,
  };
}
