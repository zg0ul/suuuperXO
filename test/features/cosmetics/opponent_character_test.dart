import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';

void main() {
  test('the opponent never wears the equipped mascot', () {
    for (final id in [CosmeticIds.characterExo, CosmeticIds.characterOla, CosmeticIds.characterBloo]) {
      expect(opponentCharacterFor(id), isNot(id));
    }
  });

  test('Ola is answered by Exo, everyone else by Ola', () {
    expect(opponentCharacterFor(CosmeticIds.characterOla), CosmeticIds.characterExo);
    expect(opponentCharacterFor(CosmeticIds.characterExo), CosmeticIds.characterOla);
    expect(opponentCharacterFor(CosmeticIds.characterBloo), CosmeticIds.characterOla);
  });
}
