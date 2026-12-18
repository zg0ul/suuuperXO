import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/progression/presentation/screens/achievements_screen.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/reward_summary_view.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/l10n/l10n.dart';

const _win = MatchFacts(
  variant: GameVariant.classic,
  opponent: OpponentKind.bot,
  bot: BotDifficulty.impossible,
  outcome: MatchOutcome.win,
  moveCount: 40,
);

void main() {
  late ProviderContainer container;
  final haptics = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    haptics.clear();
  });

  Future<void> pump(WidgetTester tester, Widget child, {bool reduceMotion = false}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: Scaffold(body: child),
        ),
      ),
    );
  }

  AppLocalizations l10n(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Widget result({required VoidCallback onPlayAgain}) => MatchResultView(
    celebrate: true,
    headline: 'You won!',
    subline: '3 boards in a row',
    left: (characterId: 'character.exo', state: CharacterState.victory, side: Player.playerOne, size: 168),
    right: (characterId: 'character.ola', state: CharacterState.defeat, side: Player.playerTwo, size: 84),
    onPlayAgain: onPlayAgain,
    onMenu: () {},
    rewards: const RewardSummaryView(eventId: 'match:m1'),
  );

  void pay() =>
      container.read(progressionProvider.notifier).recordMatch(matchId: 'm1', facts: _win, trust: RewardTrust.offline);

  testWidgets('shows nothing until the reward is known, and never blocks Play again', (tester) async {
    var taps = 0;
    await pump(tester, result(onPlayAgain: () => taps++));
    expect(find.text(l10n(tester).rewardXp(48 + 20 + 100)), findsNothing);
    await tester.tap(find.text(l10n(tester).playAgain));
    expect(taps, 1, reason: 'usable before the reward arrives');

    pay();
    await tester.pump();
    expect(find.text(l10n(tester).rewardXp(168)), findsOneWidget);
    // Mid-animation: the bar is still filling, and the button still works.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(l10n(tester).playAgain));
    expect(taps, 2);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(l10n(tester).rewardLevelUp(2)), findsOneWidget);
    expect(find.text(l10n(tester).rewardAchievement(l10n(tester).achievementGiantSlayer)), findsOneWidget);
    expect(haptics.where((h) => h.contains('medium')), hasLength(1), reason: 'one haptic for the unlocks');
    await tester.tap(find.text(l10n(tester).playAgain));
    expect(taps, 3);
  });

  testWidgets('with reduced motion the final values show at once', (tester) async {
    pay();
    await pump(tester, const RewardSummaryView(eventId: 'match:m1'), reduceMotion: true);
    expect(find.text(l10n(tester).rewardLevelUp(2)), findsOneWidget, reason: 'no counting up first');
    expect(find.bySemanticsLabel(RegExp('Level 2, ')), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a match too short to count says so', (tester) async {
    container
        .read(progressionProvider.notifier)
        .recordMatch(
          matchId: 'short',
          facts: const MatchFacts(
            variant: GameVariant.classic,
            opponent: OpponentKind.online,
            outcome: MatchOutcome.win,
            moveCount: 4,
          ),
          trust: RewardTrust.verifiedOnline,
        );
    await pump(tester, const RewardSummaryView(eventId: 'match:short'));
    expect(find.text(l10n(tester).rewardTooShort(10)), findsOneWidget);
  });

  testWidgets('the Achievements screen lists every achievement with its state', (tester) async {
    for (var i = 0; i < 3; i++) {
      container
          .read(progressionProvider.notifier)
          .recordMatch(
            matchId: 'w$i',
            facts: const MatchFacts(
              variant: GameVariant.classic,
              opponent: OpponentKind.bot,
              bot: BotDifficulty.medium,
              outcome: MatchOutcome.win,
              moveCount: 30,
            ),
            trust: RewardTrust.offline,
          );
    }
    await pump(tester, const AchievementsScreen());
    final t = l10n(tester);
    expect(find.text(t.achievementsSubtitle(1, 9)), findsOneWidget);
    expect(find.text(t.achievementUnlocked), findsOneWidget, reason: 'first_victory');
    expect(find.text(t.achievementProgress(3, 5)), findsOneWidget, reason: 'five_wins counts up');
    await tester.scrollUntilVisible(find.text(t.achievementFlawless), 200);
    expect(find.text(t.achievementLocked), findsWidgets);
  });
}
