import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/undo_window.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Shows the window for [moves] as text: the seconds left, or "closed".
class _Probe extends HookWidget {
  const _Probe({required this.moves, required this.onWindow});

  final int moves;
  final void Function(UndoWindow) onWindow;

  @override
  Widget build(BuildContext context) {
    final window = useUndoWindow(moves);
    onWindow(window);
    return Text('${window.secondsLeft ?? 'closed'}', textDirection: TextDirection.ltr);
  }
}

void main() {
  group('useUndoWindow', () {
    late UndoWindow window;
    Future<void> pump(WidgetTester tester, int moves) =>
        tester.pumpWidget(_Probe(moves: moves, onWindow: (w) => window = w));

    testWidgets('nothing to undo before the first move', (tester) async {
      await pump(tester, 0);
      expect(find.text('closed'), findsOneWidget);
    });

    testWidgets('counts down from 5 after a move, then closes', (tester) async {
      await pump(tester, 1);
      expect(find.text('5'), findsOneWidget);
      for (final left in ['4', '3', '2', '1']) {
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(left), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('closed'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('closed'), findsOneWidget, reason: 'stays closed until the next move');
    });

    testWidgets('the next move opens a fresh window', (tester) async {
      await pump(tester, 1);
      await tester.pump(const Duration(seconds: 3));
      await pump(tester, 2);
      expect(find.text('5'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('1'), findsOneWidget, reason: 'the old count does not cut the new one short');
    });

    testWidgets('after an undo it stays closed until the player moves again', (tester) async {
      await pump(tester, 3);
      window.close();
      await tester.pump();
      expect(find.text('closed'), findsOneWidget);
      await pump(tester, 4);
      expect(find.text('5'), findsOneWidget);
    });
  });

  testWidgets('in a bot match, Undo counts down after your move and then locks', (tester) async {
    final l10n = AppLocalizationsEn();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    container.read(gameControllerProvider.notifier).startGame(bot: BotDifficulty.easy);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: GameScreen(params: GameParams(vsBot: true)),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(l10n.undo), findsOneWidget, reason: 'nothing to undo yet');

    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.pump();
    expect(find.text(l10n.undoCountdown(5)), findsOneWidget);
    // The bot answers; the window still runs from your move.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(gameControllerProvider).currentPlayer, Player.playerOne);
    expect(find.text(l10n.undoCountdown(4)), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text(l10n.undo), findsOneWidget);
    await tester.tap(find.text(l10n.undo));
    await tester.pump();
    expect(container.read(gameControllerProvider.notifier).canUndo, isTrue, reason: 'the moves are still there');
    expect(container.read(gameControllerProvider).boards[0].cells[7].owner, Player.playerOne, reason: 'Undo locked');

    // Cell animations leave short timers; unmount and let them run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
