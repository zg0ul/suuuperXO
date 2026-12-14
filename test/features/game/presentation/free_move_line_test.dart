import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// O takes the centre board with (4, 2); X then sends O back to it with (2, 4).
const _xSendsOToFinishedCentre = [(4, 3), (3, 4), (4, 4), (4, 0), (0, 4), (4, 1), (1, 4), (4, 2), (2, 4)];

void main() {
  testWidgets('the match explains a free move by the finished board that caused it', (tester) async {
    final l10n = AppLocalizationsEn();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: GameScreen(params: GameParams()),
        ),
      ),
    );
    final controller = container.read(gameControllerProvider.notifier)..startGame();
    for (final (b, c) in _xSendsOToFinishedCentre) {
      controller.makeMove(b, c);
    }
    await tester.pump();
    expect(find.text(l10n.freeMoveYours(l10n.tutorialPosition('4'))), findsOneWidget);

    // O uses it. Pass-and-play names the side that had it, for the other player.
    controller.makeMove(0, 0);
    await tester.pump();
    expect(find.text(l10n.freeMoveTheyHad(l10n.playerNumber(2), l10n.tutorialPosition('4'))), findsOneWidget);

    // An ordinary move after that needs no note.
    controller.makeMove(0, 1);
    await tester.pump();
    expect(find.textContaining('anywhere'), findsNothing);

    // Cell animations leave short timers; unmount and let them run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
