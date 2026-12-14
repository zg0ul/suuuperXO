import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The player-facing name and description of an achievement. Unknown ids (a newer build's) read as the id.
extension AchievementCopy on AchievementDefinition {
  String name(AppLocalizations l10n) => achievementName(l10n, id);

  String description(AppLocalizations l10n) => switch (id) {
    AchievementIds.firstVictory => l10n.achievementFirstVictoryDescription,
    AchievementIds.fiveWins => l10n.achievementFiveWinsDescription,
    AchievementIds.giantSlayer => l10n.achievementGiantSlayerDescription,
    AchievementIds.centerStage => l10n.achievementCenterStageDescription,
    AchievementIds.comeback => l10n.achievementComebackDescription,
    AchievementIds.rushWinner => l10n.achievementRushWinnerDescription,
    AchievementIds.puzzleWeek => l10n.achievementPuzzleWeekDescription,
    AchievementIds.friendWin => l10n.achievementFriendWinDescription,
    AchievementIds.flawless => l10n.achievementFlawlessDescription,
    _ => id,
  };
}

String achievementName(AppLocalizations l10n, String id) => switch (id) {
  AchievementIds.firstVictory => l10n.achievementFirstVictory,
  AchievementIds.fiveWins => l10n.achievementFiveWins,
  AchievementIds.giantSlayer => l10n.achievementGiantSlayer,
  AchievementIds.centerStage => l10n.achievementCenterStage,
  AchievementIds.comeback => l10n.achievementComeback,
  AchievementIds.rushWinner => l10n.achievementRushWinner,
  AchievementIds.puzzleWeek => l10n.achievementPuzzleWeek,
  AchievementIds.friendWin => l10n.achievementFriendWin,
  AchievementIds.flawless => l10n.achievementFlawless,
  _ => id,
};
