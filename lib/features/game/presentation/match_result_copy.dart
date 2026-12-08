import 'package:suuuperxo/features/game/domain/match_recap.dart';
import 'package:suuuperxo/l10n/l10n.dart';

typedef MatchResultCopy = ({String headline, String subline});

/// The words for a [recap]. [winnerName] is who won ("You" for the human against the bot, flagged by [winnerIsYou]);
/// it is ignored for draws.
MatchResultCopy matchResultCopy(
  AppLocalizations l10n,
  MatchRecap recap, {
  required String winnerName,
  bool winnerIsYou = false,
}) {
  final headline = switch (recap.headline) {
    MatchHeadline.giantSlayer => l10n.resultGiantSlayer,
    MatchHeadline.flawless => l10n.resultFlawless,
    MatchHeadline.speedrun => l10n.resultSpeedrun,
    MatchHeadline.photoFinish => l10n.resultPhotoFinish,
    MatchHeadline.wonOnTime => l10n.timeUpWon(winnerName),
    MatchHeadline.won => winnerIsYou ? l10n.resultYouWon : l10n.matchWon(winnerName),
    MatchHeadline.timesUp => l10n.resultTimesUp,
    MatchHeadline.soClose => l10n.resultSoClose,
    MatchHeadline.toughOne => l10n.resultToughOne,
    MatchHeadline.lost => l10n.resultLost,
    MatchHeadline.stalemate => l10n.resultStalemate,
  };
  final subline = recap.isDraw
      ? l10n.resultDrawSubline(recap.moves, recap.winnerBoards, recap.loserBoards)
      : recap.timedOut
      ? l10n.resultTimeoutSubline(recap.moves, recap.winnerBoards, recap.loserBoards)
      : l10n.resultWonSubline(winnerName, recap.moves, recap.winnerBoards, recap.loserBoards);
  return (headline: headline, subline: subline);
}
