import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The Locker's category tabs. Effects holds placement animations only: the one victory celebration that is
/// available is the default, and the other is coming soon, so there is nothing to browse or preview yet.
// ponytail: add victory celebrations to Effects once an available non-default one (and its preview) exists.
enum LockerTab {
  characters(CosmeticCategory.character),
  symbols(CosmeticCategory.symbolStyle),
  boards(CosmeticCategory.boardTheme),
  effects(CosmeticCategory.placementAnimation);

  const LockerTab(this.category);

  final CosmeticCategory category;

  String label(AppLocalizations l10n) => switch (this) {
    characters => l10n.lockerTabCharacters,
    symbols => l10n.lockerTabSymbols,
    boards => l10n.lockerTabBoards,
    effects => l10n.lockerTabEffects,
  };
}
