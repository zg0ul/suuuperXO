import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';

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

/// How an item is obtained. [Free] and [MatchesCompleted] are satisfiable today; the rest let a locked item explain itself.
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

class Level extends UnlockCondition {
  final int level;
  const Level(this.level);
}

class Achievement extends UnlockCondition {
  final String id;
  const Achievement(this.id);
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

class Purchase extends UnlockCondition {
  final String productId;
  const Purchase(this.productId);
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
    'symbol.neon' => l10n.symbolNeon,
    'symbol.chunky' => l10n.symbolChunky,
    'symbol.doodle' => l10n.symbolDoodle,
    'symbol.pixel' => l10n.symbolPixel,
    'board.default_dark' => l10n.defaultDark,
    'board.arctic_white' => l10n.arcticWhite,
    'board.forest' => l10n.forest,
    'board.neon_arcade' => l10n.neonArcade,
    'board.midnight_sakura' => l10n.midnightSakura,
    'board.obsidian_gold' => l10n.obsidianGold,
    'place.pop' => l10n.placePop,
    'place.stamp' => l10n.placeStamp,
    'victory.confetti' => l10n.victoryConfetti,
    'victory.mascot_dance' => l10n.victoryMascotDance,
    _ => id,
  };
}

/// A board theme: the X/O palette plus every surface of the board they are drawn on.
///
/// Readability contract (enforced per theme in the cosmetics test): X and O reach 3:1 on the board, active
/// tint, last-move highlight and won-board fill; [activeBorder] reaches 3:1 on [preview] and is the legal-move
/// signal that does not depend on the tint.
class BoardThemeDefinition extends CosmeticDefinition {
  /// Board background; also the swatch the shop shows.
  final Color preview;
  final Color x;
  final Color o;

  /// Grid lines, tied-board fill and similar neutral marks, drawn at fixed alphas of this colour.
  final Color ink;

  /// Tint over the board(s) the player may move in.
  final Color activeFill;

  /// Border around the board(s) the player may move in.
  final Color activeBorder;

  /// X/O for app chrome (logo, player indicators, buttons) on the dark app surfaces; defaults to the board
  /// marks. Light boards need their own: marks tuned for a light board are unreadable on dark chrome.
  final Color? chromeX;
  final Color? chromeO;
  Color get accentX => chromeX ?? x;
  Color get accentO => chromeO ?? o;

  const BoardThemeDefinition({
    required super.id,
    required this.preview,
    required this.x,
    required this.o,
    this.ink = const Color(0xFFFFFFFF),
    this.activeFill = const Color(0x2FFFB347),
    this.activeBorder = const Color(0x87FFB347),
    this.chromeX,
    this.chromeO,
  }) : super(category: CosmeticCategory.boardTheme);
}
