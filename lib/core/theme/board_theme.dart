import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Cosmetic mark palettes. Applying one recolours X and O everywhere through
/// [AppSettings]; [preview] is only the swatch background in pickers.
// ponytail: themes recolour marks only; full board/background theming when the shop sells themes.
enum BoardTheme {
  defaultDark(preview: Color(0xFF0D0F1A), x: Color(0xFF00D4AA), o: Color(0xFFFF6B9D)),
  arcticWhite(preview: Color(0xFFF0F4FF), x: Color(0xFF60A5FA), o: Color(0xFFF87171)),
  forest(preview: Color(0xFF0A1A0A), x: Color(0xFF22C55E), o: Color(0xFFF59E0B)),
  neonArcade(preview: Color(0xFF0A0A1A), x: Color(0xFF00FFFF), o: Color(0xFFFF00FF)),
  midnightSakura(preview: Color(0xFF1A0A12), x: Color(0xFFFF6B9D), o: Color(0xFFB794F4)),
  obsidianGold(preview: Color(0xFF0F0E09), x: Color(0xFFFFD700), o: Color(0xFFC0C0C0));

  const BoardTheme({required this.preview, required this.x, required this.o});

  final Color preview;
  final Color x;
  final Color o;

  String label(AppLocalizations l10n) => switch (this) {
    defaultDark => l10n.defaultDark,
    arcticWhite => l10n.arcticWhite,
    forest => l10n.forest,
    neonArcade => l10n.neonArcade,
    midnightSakura => l10n.midnightSakura,
    obsidianGold => l10n.obsidianGold,
  };
}
