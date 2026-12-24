import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/coach_copy.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_ar.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';

BoardState _board(String cells, [BoardStatus status = BoardStatus.active]) => BoardState(
  cells: [
    for (final c in cells.split(''))
      CellState(owner: c == 'X' ? Player.playerOne : (c == 'O' ? Player.playerTwo : null)),
  ],
  status: status,
);

/// X captures the top left board with its top right cell, which would send O to the top right board.
GameState _beforeCapture(GameVariant variant) => GameState.initial(variant: variant).copyWith(
  boards: [_board('XX.O.....'), _board('XO.O.....'), for (var i = 2; i < 9; i++) _board('.........')],
  currentPlayer: Player.playerOne,
  nextBoardIndex: 0,
  moveCount: 6,
);

void main() {
  final l10n = AppLocalizationsEn();
  final repo = GameRepository();
  const p1 = Player.playerOne;
  const p2 = Player.playerTwo;
  String name(Player p) => p == p1 ? 'You' : 'Bot';
  const capture = (boardIdx: 0, cellIdx: 2);

  group('coachNote after a wipe', () {
    final wiped = repo.makeMove(_beforeCapture(GameVariant.resetRush), 0, 2);

    test('the capture is a wipe, not a free move from a finished board', () {
      expect(wiped.nextBoardIndex, isNull);
      final note = coachNote(wiped, last: capture, previous: (boardIdx: 1, cellIdx: 0));
      expect(note.wiped, isTrue);
      expect(note.freeFrom, isNull, reason: 'the top right board is open and empty, not finished');
      expect(
        freeMoveLine(l10n, note, toMove: p2, nameOf: name, free: true, me: p1),
        'The open boards were wiped, so Bot can play anywhere.',
      );
      expect(
        freeMoveLine(l10n, note, toMove: p2, nameOf: name, free: true),
        'Wipe! The open boards are cleared. Play in any open board.',
      );
    });

    test('online, with no earlier move known, it still reads as a wipe', () {
      final note = coachNote(wiped, last: capture);
      expect(freeMoveLine(l10n, note, toMove: p2, nameOf: name, free: true, me: p2), l10n.freeMoveWipeYours);
    });

    test('the move after a wipe is explained by the wipe', () {
      final next = repo.makeMove(wiped, 7, 4);
      const reply = (boardIdx: 7, cellIdx: 4);
      final note = coachNote(next, last: reply, previous: capture);
      expect(note.wiped, isFalse);
      expect(note.lastFreeFrom, isNull);
      expect(note.lastAfterWipe, isTrue);
      expect(
        freeMoveLine(l10n, note, toMove: p1, nameOf: name, free: false, me: p1),
        'Bot played anywhere because the boards were wiped.',
      );
    });

    test('Arabic has every wipe line', () {
      final ar = AppLocalizationsAr();
      final note = coachNote(wiped, last: capture);
      expect(freeMoveLine(ar, note, toMove: p2, nameOf: name, free: true), ar.freeMoveWipeYours);
      expect(ar.freeMoveWipeTheirs('Ola'), contains('Ola'));
      expect(ar.resetAnnouncement, isNotEmpty);
    });
  });

  test('a Classic capture is never a wipe', () {
    final classic = repo.makeMove(_beforeCapture(GameVariant.classic), 0, 2);
    final note = coachNote(classic, last: capture, previous: (boardIdx: 1, cellIdx: 0));
    expect(note.wiped, isFalse);
    expect(note.sentTo, 2);
    final after = coachNote(repo.makeMove(classic, 2, 4), last: (boardIdx: 2, cellIdx: 4), previous: capture);
    expect(after.lastAfterWipe, isFalse);
    expect(after.lastForced, isTrue);
  });
}
