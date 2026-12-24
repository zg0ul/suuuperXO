import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The variant's name as players see it.
String variantName(AppLocalizations l10n, GameVariant variant) => switch (variant) {
  GameVariant.classic => l10n.classic,
  GameVariant.resetRush => l10n.resetRush,
};

/// One line saying what makes the variant different.
String variantTagline(AppLocalizations l10n, GameVariant variant) => switch (variant) {
  GameVariant.classic => l10n.classicTagline,
  GameVariant.resetRush => l10n.resetRushTagline,
};

/// "Classic", or "Reset Rush · 15s" when a clock runs.
String matchSetupLabel(AppLocalizations l10n, GameVariant variant, TimeControl timeControl) {
  final name = variantName(l10n, variant);
  final seconds = timeControl.turnSeconds;
  return seconds == null ? name : l10n.variantWithClock(name, seconds);
}

/// "No timer" or "15s per turn".
String timeControlLabel(AppLocalizations l10n, TimeControl timeControl) {
  final seconds = timeControl.turnSeconds;
  return seconds == null ? l10n.timeUntimed : l10n.timePerTurn(seconds);
}
