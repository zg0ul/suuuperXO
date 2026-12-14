import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/presentation/coach_copy.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();
  const p1 = Player.playerOne;
  const p2 = Player.playerTwo;
  String name(Player p) => p == p1 ? 'You' : 'Bot';

  group('free-move line in every match', () {
    test('your free move names the finished board that caused it', () {
      const note = CoachNote(last: (boardIdx: 2, cellIdx: 4), lastMover: p2, freeFrom: 4);
      expect(
        freeMoveLine(l10n, note, toMove: p1, nameOf: name, free: false, me: p1),
        'Free move! The center board is finished, so play in any open board.',
      );
    });

    test("the bot's free move is explained while it thinks and after it lands", () {
      const thinking = CoachNote(last: (boardIdx: 2, cellIdx: 4), lastMover: p1, freeFrom: 4);
      expect(
        freeMoveLine(l10n, thinking, toMove: p2, nameOf: name, free: false, me: p1),
        'Bot was sent to the finished center board, so they can play anywhere.',
      );
      const landed = CoachNote(last: (boardIdx: 0, cellIdx: 6), lastMover: p2, lastFreeFrom: 4, sentTo: 6);
      expect(
        freeMoveLine(l10n, landed, toMove: p1, nameOf: name, free: false, me: p1),
        'Bot played anywhere because the center board was finished.',
      );
    });

    test('your own free move is not explained back to you, and ordinary moves say nothing', () {
      const yours = CoachNote(last: (boardIdx: 0, cellIdx: 6), lastMover: p1, lastFreeFrom: 4, sentTo: 6);
      expect(freeMoveLine(l10n, yours, toMove: p2, nameOf: name, free: false, me: p1), isNull);
      const plain = CoachNote(last: (boardIdx: 0, cellIdx: 6), lastMover: p1, sentTo: 6);
      expect(freeMoveLine(l10n, plain, toMove: p2, nameOf: name, free: false, me: p1), isNull);
      expect(freeMoveLine(l10n, const CoachNote(), toMove: p1, nameOf: name, free: false, me: p1), isNull);
    });

    test('a free position with no known last move still gets the plain line, for its mover only', () {
      expect(freeMoveLine(l10n, const CoachNote(), toMove: p1, nameOf: name, free: true, me: p1), l10n.freeMoveHint);
      expect(freeMoveLine(l10n, const CoachNote(), toMove: p2, nameOf: name, free: true, me: p1), isNull);
    });

    test('pass-and-play speaks to whoever holds the phone', () {
      const note = CoachNote(last: (boardIdx: 2, cellIdx: 4), lastMover: p1, freeFrom: 4);
      expect(freeMoveLine(l10n, note, toMove: p2, nameOf: name, free: false), startsWith('Free move!'));
    });
  });

  group('coached practice game', () {
    test('the opening explains that the cell you pick sends the rival', () {
      final lines = coachLines(l10n, const CoachNote(), toMove: p1, rival: 'Ola')!;
      expect(lines.title, 'Practice game');
      expect(lines.body, contains('sends Ola to the matching board'));
    });

    test('your move says where it sends the rival, and why', () {
      const note = CoachNote(last: (boardIdx: 4, cellIdx: 0), lastMover: p1, sentTo: 0);
      final lines = coachLines(l10n, note, toMove: p2, rival: 'Ola')!;
      expect(lines.title, 'Ola must play in the top left board');
      expect(lines.body, 'You played the top left cell, so Ola goes to the top left board.');
    });

    test('sending the rival to a finished board says that is why they may play anywhere', () {
      const note = CoachNote(last: (boardIdx: 2, cellIdx: 4), lastMover: p1, freeFrom: 4);
      final lines = coachLines(l10n, note, toMove: p2, rival: 'Ola')!;
      expect(lines.title, 'Ola can play anywhere');
      expect(lines.body, "You sent Ola to the center board, but it's already finished.");
    });

    test("the rival's move tells you where to play; your free move says why", () {
      const sent = CoachNote(last: (boardIdx: 0, cellIdx: 8), lastMover: p2, sentTo: 8);
      final lines = coachLines(l10n, sent, toMove: p1, rival: 'Ola')!;
      expect(lines.title, 'Your turn: play in the bottom right board');
      expect(lines.body, 'Ola played the bottom right cell, so you go to the bottom right board.');

      const free = CoachNote(last: (boardIdx: 0, cellIdx: 4), lastMover: p2, freeFrom: 4);
      final freeLines = coachLines(l10n, free, toMove: p1, rival: 'Ola')!;
      expect(freeLines.title, 'Free move! Play in any open board');
      expect(freeLines.body, "Ola sent you to the center board, but it's already finished.");
    });

    test("after the rival's free move, the tip says they used it, then where you go", () {
      const note = CoachNote(last: (boardIdx: 5, cellIdx: 0), lastMover: p2, lastFreeFrom: 3, sentTo: 0);
      final lines = coachLines(l10n, note, toMove: p1, rival: 'Ola')!;
      expect(lines.title, 'Ola used the free move on the right board');
      expect(lines.body, 'Ola played the top left cell, so you go to the top left board.');
    });

    test('winning or drawing a small board leads the tip', () {
      const won = CoachNote(
        last: (boardIdx: 4, cellIdx: 2),
        lastMover: p1,
        closed: BoardStatus.wonByPlayerOne,
        sentTo: 2,
      );
      expect(coachLines(l10n, won, toMove: p2, rival: 'Ola')!.title, 'You won the center board!');
      const lost = CoachNote(
        last: (boardIdx: 4, cellIdx: 2),
        lastMover: p2,
        closed: BoardStatus.wonByPlayerTwo,
        sentTo: 2,
      );
      expect(coachLines(l10n, lost, toMove: p1, rival: 'Ola')!.title, 'Ola won the center board');
      const tied = CoachNote(last: (boardIdx: 4, cellIdx: 2), lastMover: p2, closed: BoardStatus.tied, sentTo: 2);
      expect(coachLines(l10n, tied, toMove: p1, rival: 'Ola')!.title, 'The center board is a draw');
    });

    test('a finished game has no tip', () {
      const over = CoachNote(last: (boardIdx: 4, cellIdx: 2), lastMover: p1, closed: BoardStatus.wonByPlayerOne);
      expect(coachLines(l10n, over, toMove: p2, rival: 'Ola'), isNull);
    });
  });
}
