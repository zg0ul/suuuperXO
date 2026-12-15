import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

void main() {
  test('the opponent never wears the equipped mascot', () {
    for (final c in cosmeticsIn(CosmeticCategory.character)) {
      final id = c.id;
      expect(opponentCharacterFor(id), isNot(id));
    }
  });

  test('Ola is answered by Exo, everyone else by Ola', () {
    expect(opponentCharacterFor(CosmeticIds.characterOla), CosmeticIds.characterExo);
    expect(opponentCharacterFor(CosmeticIds.characterExo), CosmeticIds.characterOla);
    expect(opponentCharacterFor(CosmeticIds.characterBloo), CosmeticIds.characterOla);
  });

  test('an online friend shows their own mascot, or the stand-in when this build does not know it', () {
    const mine = CosmeticIds.characterExo;
    expect(friendCharacter(CosmeticIds.characterBloo, mine: mine), CosmeticIds.characterBloo);
    expect(friendCharacter(mine, mine: mine), mine);
    for (final unknown in [null, 'character.from_the_future', 'board.forest']) {
      expect(friendCharacter(unknown, mine: mine), CosmeticIds.characterOla, reason: '$unknown');
    }
  });
}
