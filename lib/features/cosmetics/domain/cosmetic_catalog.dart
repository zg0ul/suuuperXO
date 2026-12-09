import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

const _allStates = {...CharacterState.values};

const cosmeticCatalog = <CosmeticDefinition>[
  CosmeticDefinition(id: CosmeticIds.characterExo, category: CosmeticCategory.character, supportedStates: _allStates),
  CosmeticDefinition(id: CosmeticIds.characterOla, category: CosmeticCategory.character, supportedStates: _allStates),
  CosmeticDefinition(
    id: CosmeticIds.characterBloo,
    category: CosmeticCategory.character,
    supportedStates: _allStates,
    unlock: MatchesCompleted(10),
  ),
  CosmeticDefinition(id: 'symbol.neon', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: 'symbol.chunky', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: 'symbol.doodle', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: CosmeticIds.symbolPixel, category: CosmeticCategory.symbolStyle, unlock: MatchesCompleted(20)),
  // Each theme owns the whole board surface. Marks must hit >=3:1 on every layer they sit on (board, active
  // tint, last-move highlight, won-board fill); the catalog test composites and checks all of them per theme.
  BoardThemeDefinition(
    id: 'board.default_dark',
    preview: Color(0xFF0D0F1A),
    x: Color(0xFF00D4AA),
    o: Color(0xFFFF6B9D),
  ),
  // A genuinely light board: ink grid, darker marks, and a darker amber so the legal-move border still reads.
  BoardThemeDefinition(
    id: 'board.arctic_white',
    preview: Color(0xFFF0F4FF),
    x: Color(0xFF1E40AF),
    o: Color(0xFFC2410C),
    ink: Color(0xFF1B2440),
    activeFill: Color(0x66FFB347),
    activeBorder: Color(0xFFB45309),
    chromeX: Color(0xFF3B82F6),
    chromeO: Color(0xFFFB923C),
  ),
  BoardThemeDefinition(id: 'board.forest', preview: Color(0xFF0A1A0A), x: Color(0xFF22C55E), o: Color(0xFFF06A10)),
  BoardThemeDefinition(id: 'board.neon_arcade', preview: Color(0xFF0A0A1A), x: Color(0xFF00FFFF), o: Color(0xFFFF00FF)),
  BoardThemeDefinition(
    id: 'board.midnight_sakura',
    preview: Color(0xFF1A0A12),
    x: Color(0xFFFF6B9D),
    o: Color(0xFFD2B8FF),
  ),
  BoardThemeDefinition(
    id: 'board.obsidian_gold',
    preview: Color(0xFF0F0E09),
    x: Color(0xFFFFD700),
    o: Color(0xFFE07B39),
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
