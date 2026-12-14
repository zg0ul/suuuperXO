import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/data/firebase_results_source.dart';

void main() {
  test('a result carries its own mode and length, so a room that moved on does not matter', () {
    expect(storedDetails({'turnSeconds': 15, 'moveCount': 41}), (15, 41));
    expect(storedDetails({'turnSeconds': null, 'moveCount': 30}), (null, 30), reason: 'Classic');
  });

  test('an older result without them, or with odd values, falls back to reading the room', () {
    expect(storedDetails({'roomId': 'r'}), isNull);
    expect(storedDetails({'moveCount': 30}), isNull, reason: 'no clock stored, so the mode is unknown');
    expect(storedDetails({'turnSeconds': 'fast', 'moveCount': 30}), isNull);
    expect(storedDetails({'turnSeconds': 15, 'moveCount': 30.5}), isNull);
  });

  test('a result names its variant only when it is not Classic, and an unknown one is not read as Classic', () {
    expect(storedVariant({'turnSeconds': null}), GameVariant.classic, reason: 'results before variants');
    expect(storedVariant({'variant': 'reset_rush'}), GameVariant.resetRush);
    expect(storedVariant({'variant': 'gravity'}), isNull, reason: 'a newer app variant is skipped');
  });
}
