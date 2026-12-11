import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';

/// The mascot shown for an opponent who has none of their own: the bot, the second player on this phone, or an
/// online friend whose app did not send one. Exo for a player who equipped Ola, otherwise Ola, so the two never match.
String opponentCharacterFor(String equippedId) =>
    equippedId == CosmeticIds.characterOla ? CosmeticIds.characterExo : CosmeticIds.characterOla;

/// The mascot an online friend brought, when this build knows it. A newer app's mascot or none gets the stand-in.
String friendCharacter(String? synced, {required String mine}) =>
    characterById(synced)?.id ?? opponentCharacterFor(mine);
