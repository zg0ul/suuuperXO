import 'package:suuuperxo/l10n/l10n.dart';

enum BoardTheme {
  defaultDark,
  arcticWhite,
  forest,
  neonArcade,
  midnightSakura,
  obsidianGold;

  String label(AppLocalizations l10n) => switch (this) {
    defaultDark => l10n.defaultDark,
    arcticWhite => l10n.arcticWhite,
    forest => l10n.forest,
    neonArcade => l10n.neonArcade,
    midnightSakura => l10n.midnightSakura,
    obsidianGold => l10n.obsidianGold,
  };
}
