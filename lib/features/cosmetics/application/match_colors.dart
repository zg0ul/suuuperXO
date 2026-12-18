import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

typedef MarkColors = ({Color x, Color o});

/// [marks] sit on the board, [accents] on the dark app surfaces around it.
typedef MatchColors = ({MarkColors marks, MarkColors accents});

/// Who wears what in a match. Shape is the letter, colour is the player:
///
/// - You and your marks share one colour, and it stays yours when a rematch swaps X and O ([mySide]).
/// - A theme dresses both players: its first colour is yours, its second theirs.
/// - On a board that keeps character colours, each mascot wears its own. If both picked the same one, the other
///   player's wears its rival colour, so your own never changes. A mascot that does not keep its colour
///   ([CharacterDefinition.keepsColorOnBoard]), or one this build does not know, makes both fall back to the theme's.
MatchColors matchColors(
  BoardThemeDefinition theme, {
  required String mine,
  required String theirs,
  Player mySide = Player.playerOne,
}) {
  final me = characterById(mine);
  final other = characterById(theirs);
  final own =
      theme.charactersKeepColors && me != null && other != null && me.keepsColorOnBoard && other.keepsColorOnBoard;
  final otherColor = mine == theirs ? other?.rivalColor : other?.color;

  MarkColors bySide(Color you, Color them) => mySide == Player.playerOne ? (x: you, o: them) : (x: them, o: you);
  return own
      ? (marks: bySide(me.color, otherColor!), accents: bySide(me.color, otherColor))
      : (marks: bySide(theme.you, theme.them), accents: bySide(theme.accentYou, theme.accentThem));
}
