import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The Locker's category tabs. Effects holds placement animations and victory celebrations; a celebration that is
/// still coming soon is hidden by the screen like any other unreleased item.
enum LockerTab {
  characters([CosmeticCategory.character]),
  symbols([CosmeticCategory.symbolStyle]),
  boards([CosmeticCategory.boardTheme]),
  effects([CosmeticCategory.placementAnimation, CosmeticCategory.victoryCelebration]);

  const LockerTab(this.categories);

  final List<CosmeticCategory> categories;

  String label(AppLocalizations l10n) => switch (this) {
    characters => l10n.lockerTabCharacters,
    symbols => l10n.lockerTabSymbols,
    boards => l10n.lockerTabBoards,
    effects => l10n.lockerTabEffects,
  };
}
