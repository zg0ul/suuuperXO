import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/l10n/l10n.dart';

export 'package:suuuperxo/features/cosmetics/domain/character_state.dart';

enum CosmeticCategory {
  character,
  symbolStyle,
  boardTheme,
  placementAnimation,
  victoryCelebration,
  profileFrame,
  title,
  emote,
}

enum Rarity { common, rare, epic, legendary }

enum Availability { available, comingSoon, retired }

/// How an item is obtained. [Free], [MatchesCompleted], [Level], [Achievement] and [Coins] are satisfiable today; the
/// rest let a locked item explain itself.
sealed class UnlockCondition {
  const UnlockCondition();
}

class Free extends UnlockCondition {
  const Free();
}

/// Finish [count] games that Stats counts (bot and online).
class MatchesCompleted extends UnlockCondition {
  final int count;
  const MatchesCompleted(this.count);
}

/// Reach player level [level] (see `features/progression`).
class Level extends UnlockCondition {
  final int level;
  const Level(this.level);
}

/// Unlock the achievement [id] (see `achievementCatalog`).
class Achievement extends UnlockCondition {
  final String id;
  const Achievement(this.id);
}

/// Bought in the Locker with coins earned by playing. [price] always equals `coinPrice` of the item's rarity (the
/// cosmetics test checks it). Coins cannot be bought with money, and an item never changes how the game plays.
class Coins extends UnlockCondition {
  final int price;
  const Coins(this.price);
}

class RankedMilestone extends UnlockCondition {
  final String id;
  const RankedMilestone(this.id);
}

class DailyPuzzle extends UnlockCondition {
  final String id;
  const DailyPuzzle(this.id);
}

class SeasonalEvent extends UnlockCondition {
  final String id;
  const SeasonalEvent(this.id);
}

/// Sold for money. Owned while the player holds the store [entitlement] (a `StoreIds` value); the Locker names
/// the Supporter Pack as the way to get it.
class Purchase extends UnlockCondition {
  final String entitlement;
  const Purchase(this.entitlement);
}

/// Presentation-only item. Gameplay always runs on canonical X/O (`Player`); this never feeds game rules.
class CosmeticDefinition {
  /// Stable, never reused. Format `<prefix>.<slug>`, prefix per category (see [idPrefix]).
  final String id;
  final CosmeticCategory category;
  final Rarity rarity;
  final UnlockCondition unlock;
  final Availability availability;

  /// Null for natively painted items.
  final String? assetRef;

  /// Only meaningful for characters.
  final Set<CharacterState> supportedStates;

  const CosmeticDefinition({
    required this.id,
    required this.category,
    this.rarity = Rarity.common,
    this.unlock = const Free(),
    this.availability = Availability.available,
    this.assetRef,
    this.supportedStates = const {},
  });

  static String idPrefix(CosmeticCategory c) => switch (c) {
    CosmeticCategory.character => 'character',
    CosmeticCategory.symbolStyle => 'symbol',
    CosmeticCategory.boardTheme => 'board',
    CosmeticCategory.placementAnimation => 'place',
    CosmeticCategory.victoryCelebration => 'victory',
    CosmeticCategory.profileFrame => 'frame',
    CosmeticCategory.title => 'title',
    CosmeticCategory.emote => 'emote',
  };

  String name(AppLocalizations l10n) => switch (id) {
    'character.exo' => l10n.cosmeticExo,
    'character.ola' => l10n.cosmeticOla,
    'character.bloo' => l10n.cosmeticBloo,
    'character.zig' => l10n.cosmeticZig,
    'character.puff' => l10n.cosmeticPuff,
    'character.crown' => l10n.cosmeticCrown,
    'symbol.neon' => l10n.symbolNeon,
    'symbol.chunky' => l10n.symbolChunky,
    'symbol.doodle' => l10n.symbolDoodle,
    'symbol.pixel' => l10n.symbolPixel,
    'symbol.brush' => l10n.cosmeticSymbolBrush,
    'symbol.gilded' => l10n.cosmeticSymbolGilded,
    'board.default_dark' => l10n.defaultDark,
    'board.arctic_white' => l10n.arcticWhite,
    'board.forest' => l10n.forest,
    'board.neon_arcade' => l10n.neonArcade,
    'board.midnight_sakura' => l10n.midnightSakura,
    'board.obsidian_gold' => l10n.obsidianGold,
    'board.sunset' => l10n.cosmeticBoardSunset,
    'board.ocean_deep' => l10n.cosmeticBoardOceanDeep,
    'board.candy_pop' => l10n.cosmeticBoardCandyPop,
    'board.lava' => l10n.cosmeticBoardLava,
    'board.aurora' => l10n.cosmeticBoardAurora,
    'board.synthwave' => l10n.cosmeticBoardSynthwave,
    'place.pop' => l10n.placePop,
    'place.stamp' => l10n.placeStamp,
    'place.splash' => l10n.cosmeticPlaceSplash,
    'place.sparkle' => l10n.cosmeticPlaceSparkle,
    'victory.confetti' => l10n.victoryConfetti,
    'victory.fireworks' => l10n.cosmeticVictoryFireworks,
    'victory.mascot_dance' => l10n.victoryMascotDance,
    _ => id,
  };
}

/// A mascot and the colours it wears on boards that let characters keep their own.
class CharacterDefinition extends CosmeticDefinition {
  final Color color;

  /// Worn by the other player when both picked this mascot.
  final Color rivalColor;

  /// False for a mascot that wears the board's two colours even on a board that lets mascots keep their own. The
  /// colour-blind pairing test covers every pair of mascots that keep theirs, and the palette that stays readable
  /// has no room for more than the first three.
  final bool keepsColorOnBoard;

  const CharacterDefinition({
    required super.id,
    required this.color,
    required this.rivalColor,
    super.rarity,
    super.unlock,
    this.keepsColorOnBoard = true,
  }) : super(category: CosmeticCategory.character, supportedStates: const {...CharacterState.values});
}

/// A board theme: the two players' palette plus every surface of the board they are drawn on.
///
/// Colour means the player, never the letter: [you] and [them] keep their side when a rematch swaps X and O.
///
/// The theme dresses the whole match screen ([screen] and its text colours), not just the board.
///
/// Readability contract (enforced per theme in the cosmetics tests): both colours reach 3:1 on the board, on the
/// legal-board tint of either player, on the last-move highlight and on the won-board fill, and stay apart for
/// colour-blind players. The legal boards are outlined in the mover's colour, which already reaches 3:1 on [preview].
/// Screen text reaches 4.5:1 on [screen], and the colours mascots wear there reach 3:1.
class BoardThemeDefinition extends CosmeticDefinition {
  /// Board background; also the swatch the shop shows.
  final Color preview;

  /// What this phone's player and the other player wear: mascot and marks alike.
  final Color you;
  final Color them;

  /// True when mascots keep their own colours on this board; [you] and [them] then only colour the brand (logo).
  final bool charactersKeepColors;

  /// Grid lines, the groove between boards, tied-board fill and similar neutral marks, drawn at fixed alphas.
  final Color ink;

  /// How strongly the mover's colour tints a legal board (alpha over [preview]): strong enough to see, weak enough
  /// that marks keep 3:1 on it.
  final double legalTint;

  /// Background of the match screen around the board.
  final Color screen;

  /// Names on [screen], the quieter status and turn text, and the "your turn" highlight.
  final Color screenText;
  final Color screenMuted;
  final Color screenHighlight;

  /// A light screen: mascots and side marks there wear the board marks, which are tuned for light surfaces.
  bool get screenIsLight => screen.computeLuminance() > 0.4;

  /// The same two colours for app chrome (logo, mascots, player indicators) on the dark app surfaces; defaults to
  /// the board marks. Light boards need their own: marks tuned for a light board are unreadable on dark chrome. On a
  /// light [screen] the match uses the marks instead.
  final Color? chromeYou;
  final Color? chromeThem;
  Color get accentYou => chromeYou ?? you;
  Color get accentThem => chromeThem ?? them;

  const BoardThemeDefinition({
    required super.id,
    super.rarity,
    super.unlock,
    required this.preview,
    required this.you,
    required this.them,
    this.charactersKeepColors = false,
    this.ink = const Color(0xFFFFFFFF),
    this.legalTint = 0.16,
    this.screen = const Color(0xFF1A1D3A),
    this.screenText = const Color(0xFFFFFFFF),
    this.screenMuted = const Color(0xFFB8BEE8),
    this.screenHighlight = const Color(0xFFFFD15C),
    this.chromeYou,
    this.chromeThem,
  }) : super(category: CosmeticCategory.boardTheme);
}
