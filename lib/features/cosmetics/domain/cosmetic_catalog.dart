import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

const _allStates = {...CharacterState.values};

const cosmeticCatalog = <CosmeticDefinition>[
  CosmeticDefinition(id: CosmeticIds.characterExo, category: CosmeticCategory.character, supportedStates: _allStates),
  CosmeticDefinition(id: CosmeticIds.characterOla, category: CosmeticCategory.character, supportedStates: _allStates),
  CosmeticDefinition(id: 'symbol.neon', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: 'symbol.chunky', category: CosmeticCategory.symbolStyle),
  CosmeticDefinition(id: 'symbol.doodle', category: CosmeticCategory.symbolStyle),
  // Themes recolour marks only: the in-game board stays dark, so marks must hit >=3:1 on the real board layers
  // (dark surface, amber active tint, last-move highlight); the catalog test composites and checks them.
  // ponytail: [preview] is a swatch colour only; board-surface theming arrives with the Playful board rebuild.
  BoardThemeDefinition(
    id: 'board.default_dark',
    preview: Color(0xFF0D0F1A),
    x: Color(0xFF00D4AA),
    o: Color(0xFFFF6B9D),
  ),
  BoardThemeDefinition(
    id: 'board.arctic_white',
    preview: Color(0xFFF0F4FF),
    x: Color(0xFF3B82F6),
    o: Color(0xFFFF8A80),
  ),
  BoardThemeDefinition(id: 'board.forest', preview: Color(0xFF0A1A0A), x: Color(0xFF22C55E), o: Color(0xFFEA580C)),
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
  static const symbolChunky = 'symbol.chunky';
  static const symbolDoodle = 'symbol.doodle';
  static const placeStamp = 'place.stamp';
}
