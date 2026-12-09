import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

/// Shows [child] as if [item] were equipped, without touching the real loadout.
///
/// The board widgets read the equipped theme / symbol style / placement from providers, so a nested
/// [ProviderScope] shadows exactly those. [markColorsProvider] is overridden too: it is derived from the theme
/// but, living in the root scope, would otherwise keep reading the real equipped theme.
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
    return ProviderScope(
      overrides: [
        equippedBoardThemeProvider.overrideWithValue(theme),
        markColorsProvider.overrideWithValue((x: theme.x, o: theme.o)),
        accentColorsProvider.overrideWithValue((x: theme.accentX, o: theme.accentO)),
        equippedSymbolStyleProvider.overrideWithValue(style),
        equippedPlacementProvider.overrideWithValue(placement),
      ],
      child: child,
    );
  }
}
