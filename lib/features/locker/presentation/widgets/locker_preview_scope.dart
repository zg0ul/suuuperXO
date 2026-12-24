import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

/// Shows [child] as if [item] were equipped, without touching the real loadout.
///
/// The board widgets read the equipped theme / symbol style / placement from providers, so a nested
/// [ProviderScope] shadows exactly those. The player colours are overridden too: they are derived from the
/// theme but, living in the root scope, would otherwise keep reading the real equipped one.
class LockerPreviewScope extends ConsumerWidget {
  const LockerPreviewScope({super.key, required this.item, required this.child});

  final CosmeticDefinition item;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidate = item;
    final theme = candidate is BoardThemeDefinition ? candidate : ref.watch(equippedBoardThemeProvider);
    final style = candidate.category == CosmeticCategory.symbolStyle
        ? candidate.id
        : ref.watch(equippedSymbolStyleProvider);
    final placement = candidate.category == CosmeticCategory.placementAnimation
        ? candidate.id
        : ref.watch(equippedPlacementProvider);
    final mine = candidate.category == CosmeticCategory.character
        ? candidate.id
        : ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final colors = matchColors(theme, mine: mine, theirs: opponentCharacterFor(mine));
    return ProviderScope(
      overrides: [
        equippedBoardThemeProvider.overrideWithValue(theme),
        markColorsProvider.overrideWithValue(colors.marks),
        accentColorsProvider.overrideWithValue(colors.accents),
        equippedSymbolStyleProvider.overrideWithValue(style),
        equippedPlacementProvider.overrideWithValue(placement),
      ],
      child: child,
    );
  }
}
