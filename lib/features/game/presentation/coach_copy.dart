import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/l10n/l10n.dart';

String _at(AppLocalizations l10n, int index) => l10n.tutorialPosition('$index');

/// The free-move line every match shows: why the side to move may play anywhere, or why the other side just did.
/// [nameOf] names a side; [me] is the side on this phone, or null when two people share it. [free] is
/// `isFreeMove(game)`, for a position whose last move is not known: it still gets the plain line. Null when there
/// is nothing to explain.
String? freeMoveLine(
  AppLocalizations l10n,
  CoachNote note, {
  required Player toMove,
  required String Function(Player) nameOf,
  required bool free,
  Player? me,
}) {
  final yours = me == null || toMove == me;
  if (note.wiped) return yours ? l10n.freeMoveWipeYours : l10n.freeMoveWipeTheirs(nameOf(toMove));
  if (note.freeFrom case final finished?) {
    return yours ? l10n.freeMoveYours(_at(l10n, finished)) : l10n.freeMoveTheirs(nameOf(toMove), _at(l10n, finished));
  }
  if (note.opening && free) return yours ? l10n.freeMoveHint : null;
  // Explain the other side's free move once it lands; your own needs no explaining.
  final mover = note.lastMover;
  if (note.lastFreeFrom case final finished? when note.sentTo != null && mover != null && mover != me) {
    return l10n.freeMoveTheyHad(nameOf(mover), _at(l10n, finished));
  }
  if (note.lastAfterWipe && note.sentTo != null && mover != null && mover != me) {
    return l10n.freeMoveWipeTheyHad(nameOf(mover));
  }
  return null;
}

/// The coached first game's tip: a headline (what happened, or where to play) and the reason. You are player one
/// against [rival]. Null once the game is over.
({String title, String body})? coachLines(
  AppLocalizations l10n,
  CoachNote note, {
  required Player toMove,
  required String rival,
}) {
  final last = note.last;
  if (last == null) return (title: l10n.coachOpeningTitle, body: l10n.coachOpeningBody(rival));
  final sentTo = note.sentTo;
  final freeFrom = note.freeFrom;
  if (sentTo == null && freeFrom == null) return null;

  final yourTurn = toMove == Player.playerOne;
  final title = switch (note.closed) {
    BoardStatus.wonByPlayerOne => l10n.coachYouWonBoard(_at(l10n, last.boardIdx)),
    BoardStatus.wonByPlayerTwo => l10n.coachTheyWonBoard(rival, _at(l10n, last.boardIdx)),
    BoardStatus.tied => l10n.coachBoardTied(_at(l10n, last.boardIdx)),
    _ when yourTurn && sentTo == null => l10n.coachYourFreeMove,
    // The rival's free move lands far from where you sent them: say so, or it looks like cheating.
    _ when yourTurn && note.lastFreeFrom != null => l10n.coachTheyUsedFree(rival, _at(l10n, last.boardIdx)),
    _ when yourTurn => l10n.coachYourTurnIn(_at(l10n, sentTo!)),
    _ => sentTo == null ? l10n.coachTheyPlayAnywhere(rival) : l10n.coachTheyMustPlayIn(rival, _at(l10n, sentTo)),
  };
  final body = switch ((yourTurn, freeFrom)) {
    (true, final finished?) => l10n.coachWhyTheySentFinished(rival, _at(l10n, finished)),
    (true, null) => l10n.coachWhyTheySent(rival, _at(l10n, last.cellIdx)),
    (false, final finished?) => l10n.coachWhyYouSentFinished(rival, _at(l10n, finished)),
    (false, null) => l10n.coachWhyYouSent(_at(l10n, last.cellIdx), rival),
  };
  return (title: title, body: body);
}
