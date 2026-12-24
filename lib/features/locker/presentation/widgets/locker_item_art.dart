import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/placement_effect.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

part 'locker_item_art_parts/board_swatch.dart';
part 'locker_item_art_parts/placement_demo.dart';
part 'locker_item_art_parts/victory_demo.dart';

/// The picture of a cosmetic: the mascot, an X+O pair in the style, the board swatch, or a placement demo.
/// Locked items render exactly like owned ones; dimming is the caller's job.
class LockerItemArt extends StatelessWidget {
  const LockerItemArt({super.key, required this.item, this.size = AppSpacing.s64});

  final CosmeticDefinition item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = item;
    return switch (item.category) {
      CosmeticCategory.character => CharacterView(characterId: item.id, size: size, animate: false),
      CosmeticCategory.symbolStyle => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SymbolView(player: Player.playerOne, styleId: item.id, size: size * 0.55),
          SizedBox(width: size * 0.12),
          SymbolView(player: Player.playerTwo, styleId: item.id, size: size * 0.55),
        ],
      ),
      CosmeticCategory.boardTheme when theme is BoardThemeDefinition => _BoardSwatch(theme: theme, size: size),
      CosmeticCategory.victoryCelebration => _VictoryDemo(celebrationId: item.id, size: size),
      _ => _PlacementDemo(placementId: item.id, size: size),
    };
  }
}
