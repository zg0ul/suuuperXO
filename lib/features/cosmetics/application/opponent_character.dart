import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';

/// The mascot shown for the other side: Exo for a player who equipped Ola, otherwise Ola, so the two never match.
///
/// ponytail: bots and online opponents share this fallback because opponent cosmetics are not synced yet.
/// Replace it with the opponent's real loadout once that exists.
String opponentCharacterFor(String equippedId) =>
    equippedId == CosmeticIds.characterOla ? CosmeticIds.characterExo : CosmeticIds.characterOla;
