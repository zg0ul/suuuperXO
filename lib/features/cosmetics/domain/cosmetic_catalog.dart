import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/economy.dart';

// Brighter than the app's teal: next to pink, the darker one turns into the same grey for red-green colour blindness.
const _exo = Color(0xFF45F0CB);
const _ola = Color(0xFFFF6B9D);

const cosmeticCatalog = <CosmeticDefinition>[
  // Every pair that can meet, own colours and rivals, is checked for contrast and colour blindness in the cosmetics test.
  CharacterDefinition(id: CosmeticIds.characterExo, color: _exo, rivalColor: Color(0xFFFF8A3D)),
  CharacterDefinition(id: CosmeticIds.characterOla, color: _ola, rivalColor: Color(0xFFFFF3DC)),
  CharacterDefinition(
    id: CosmeticIds.characterBloo,
    color: Color(0xFF7C8CFF),
    rivalColor: Color(0xFFFFF3DC),
    unlock: MatchesCompleted(10),
  ),
  CosmeticDefinition(id: 'symbol.neon', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: 'symbol.chunky', category: CosmeticCategory.symbolStyle),
  // Progression rewards (docs/progression.md). Gating an item that used to be free keeps it for anyone who had it
  // equipped (`grandfatheredCosmeticsProvider`).
  CosmeticDefinition(id: CosmeticIds.symbolDoodle, category: CosmeticCategory.symbolStyle, unlock: Level(3)),
  CosmeticDefinition(id: CosmeticIds.symbolPixel, category: CosmeticCategory.symbolStyle, unlock: MatchesCompleted(20)),
  // Each theme owns the whole match screen: board surface and the screen around it. Marks must hit >=3:1 on every
  // layer they sit on (board, either player's legal tint, last-move highlight, won-board fill); the cosmetics tests
  // composite and check all of them per theme, plus the screen text and mascot colours on [screen].
  BoardThemeDefinition(
    id: 'board.default_dark',
    preview: Color(0xFF0D0F1A),
    you: _exo,
    them: _ola,
    charactersKeepColors: true,
  ),
  // A genuinely light theme: light screen and board, ink text and grid, darker marks.
  BoardThemeDefinition(
    id: 'board.arctic_white',
    preview: Color(0xFFF0F4FF),
    you: Color(0xFF1E40AF),
    them: Color(0xFFC2410C),
    ink: Color(0xFF1B2440),
    legalTint: 0.12,
    screen: Color(0xFFDCE3F4),
    screenText: Color(0xFF1B2440),
    screenMuted: Color(0xFF4A5578),
    screenHighlight: Color(0xFF9A4A06),
    chromeYou: Color(0xFF3B82F6),
    chromeThem: Color(0xFFFB923C),
  ),
  BoardThemeDefinition(
    id: 'board.forest',
    preview: Color(0xFF0A1A0A),
    you: Color(0xFF7CF29B),
    them: Color(0xFFF06A10),
    screen: Color(0xFF132A17),
    screenMuted: Color(0xFFB5D3BB),
  ),
  BoardThemeDefinition(
    id: 'board.neon_arcade',
    unlock: Achievement(AchievementIds.rushWinner),
    preview: Color(0xFF0A0A1A),
    you: Color(0xFF00FFFF),
    them: Color(0xFFFF00FF),
    screen: Color(0xFF15153A),
  ),
  BoardThemeDefinition(
    id: 'board.midnight_sakura',
    preview: Color(0xFF1A0A12),
    you: Color(0xFFFF6B9D),
    them: Color(0xFFD2B8FF),
    screen: Color(0xFF2E1424),
    screenMuted: Color(0xFFE0BCD0),
  ),
  BoardThemeDefinition(
    id: 'board.obsidian_gold',
    rarity: Rarity.epic,
    unlock: Coins(Economy.priceEpic),
    preview: Color(0xFF0F0E09),
    you: Color(0xFFFFD700),
    them: Color(0xFFE07B39),
    screen: Color(0xFF221F13),
    screenMuted: Color(0xFFD6CDB0),
    screenHighlight: Color(0xFFFFD700),
  ),
  CosmeticDefinition(id: 'place.pop', category: CosmeticCategory.placementAnimation),
  CosmeticDefinition(id: 'place.stamp', category: CosmeticCategory.placementAnimation),
  CosmeticDefinition(id: 'victory.confetti', category: CosmeticCategory.victoryCelebration),
  // Definition only until the character victory state is wired.
  CosmeticDefinition(
    id: 'victory.mascot_dance',
    category: CosmeticCategory.victoryCelebration,
    availability: Availability.comingSoon,
  ),
];

/// Equipped when nothing valid is stored. Categories without items have no default.
const defaultCosmeticIds = <CosmeticCategory, String>{
  CosmeticCategory.character: CosmeticIds.characterExo,
  CosmeticCategory.symbolStyle: 'symbol.neon',
  CosmeticCategory.boardTheme: 'board.default_dark',
  CosmeticCategory.placementAnimation: 'place.pop',
  CosmeticCategory.victoryCelebration: 'victory.confetti',
};

CosmeticDefinition? cosmeticById(String id) {
  for (final c in cosmeticCatalog) {
    if (c.id == id) return c;
  }
  return null;
}

List<CosmeticDefinition> cosmeticsIn(CosmeticCategory category) => [
  for (final c in cosmeticCatalog)
    if (c.category == category) c,
];

/// Null for ids this build does not know, such as a newer mascot picked by an online friend.
CharacterDefinition? characterById(String? id) {
  final def = id == null ? null : cosmeticById(id);
  return def is CharacterDefinition ? def : null;
}

/// Unknown ids fall back to the default theme.
BoardThemeDefinition boardThemeById(String? id) {
  final def = id == null ? null : cosmeticById(id);
  return (def is BoardThemeDefinition ? def : cosmeticById(defaultCosmeticIds[CosmeticCategory.boardTheme]!))
      as BoardThemeDefinition;
}

/// Ids the presentation layer switches on.
abstract final class CosmeticIds {
  static const characterExo = 'character.exo';
  static const characterOla = 'character.ola';
  static const characterBloo = 'character.bloo';
  static const symbolPixel = 'symbol.pixel';
  static const symbolChunky = 'symbol.chunky';
  static const symbolDoodle = 'symbol.doodle';
  static const placeStamp = 'place.stamp';
}
