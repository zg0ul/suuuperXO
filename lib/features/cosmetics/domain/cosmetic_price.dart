import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/progression/domain/economy.dart';

/// What an item of [rarity] costs in coins, when it is sold for coins at all ([Coins]).
int coinPrice(Rarity rarity) => switch (rarity) {
  Rarity.common => Economy.priceCommon,
  Rarity.rare => Economy.priceRare,
  Rarity.epic => Economy.priceEpic,
  Rarity.legendary => Economy.priceLegendary,
};
