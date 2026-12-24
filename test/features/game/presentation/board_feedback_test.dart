import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/feedback/move_feedback.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../../../support/recording_sound_player.dart';

class _FakeHaptics implements Haptics {
  final calls = <String>[];
  @override
  void place() => calls.add('place');
  @override
  void capture() => calls.add('capture');
  @override
  void select() => calls.add('select');
  @override
  void reset() => calls.add('reset');
}

late SharedPreferences _prefs;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });
  final repo = GameRepository();
  final initial = GameState.initial();

  group('moveFeedback', () {
    test('first build is silent', () {
      expect(
        moveFeedback(previous: null, next: initial, previousMove: null, nextMove: (boardIdx: 0, cellIdx: 0)),
        MoveFeedback.none,
      );
    });

    test('same move is silent, new move places, capture/end captures', () {
      final afterOne = repo.makeMove(initial, 0, 0);
      const move = (boardIdx: 0, cellIdx: 0);
      expect(moveFeedback(previous: afterOne, next: afterOne, previousMove: move, nextMove: move), MoveFeedback.none);
      expect(moveFeedback(previous: initial, next: afterOne, previousMove: null, nextMove: move), MoveFeedback.place);

      final afterTwo = repo.makeMove(afterOne, 0, 3);
      const second = (boardIdx: 0, cellIdx: 3);
      final boards = [...afterTwo.boards];
      boards[3] = boards[3].copyWith(status: BoardStatus.wonByPlayerOne);
      final captured = afterTwo.copyWith(boards: boards);
      expect(
        moveFeedback(previous: afterOne, next: captured, previousMove: move, nextMove: second),
        MoveFeedback.capture,
      );

      final ended = afterTwo.copyWith(result: GameResult.wonByPlayerOne);
      expect(moveFeedback(previous: afterOne, next: ended, previousMove: move, nextMove: second), MoveFeedback.capture);
    });

    test('undo is silent even though the last move changes', () {
      final afterOne = repo.makeMove(initial, 0, 0);
      final afterTwo = repo.makeMove(afterOne, 0, 3);
      expect(
        moveFeedback(
          previous: afterTwo,
          next: afterOne,
          previousMove: (boardIdx: 0, cellIdx: 3),
          nextMove: (boardIdx: 0, cellIdx: 0),
        ),
        MoveFeedback.none,
      );
    });
  });

  group('MetaBoardWidget feedback', () {
    testWidgets('exposes cell semantics and routes semantic taps to onMove', (tester) async {
      final handle = tester.ensureSemantics();
      final game = repo.makeMove(repo.makeMove(initial, 0, 0), 0, 1);
      final moves = <(int, int)>[];

      // After (0,0) then (0,1), next board is 1; board 1 cells are tappable.
      await tester.pumpWidget(_board(game, onMove: (b, c) => moves.add((b, c))));

      expect(find.bySemanticsLabel('Board 1, cell 1, X'), findsOneWidget);
      expect(find.bySemanticsLabel('Board 1, cell 2, O'), findsOneWidget);
      expect(find.bySemanticsLabel('Board 1, cell 3, empty'), findsOneWidget);

      final tappable = tester.getSemantics(find.bySemanticsLabel('Board 2, cell 5, empty'));
      expect(tappable.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(tappable.flagsCollection.isButton, isTrue);
      expect(tappable.flagsCollection.isEnabled, Tristate.isTrue);

      final blocked = tester.getSemantics(find.bySemanticsLabel('Board 1, cell 3, empty'));
      expect(blocked.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(blocked.flagsCollection.isButton, isFalse);

      tester.semantics.tap(find.semantics.byLabel('Board 2, cell 5, empty'));
      await tester.pump();
      expect(moves, [(1, 4)]);
      handle.dispose();
    });

    testWidgets('no tap is emitted when onMove is null', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_board(initial));
      final cell = tester.getSemantics(find.bySemanticsLabel('Board 1, cell 1, empty'));
      expect(cell.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(cell.flagsCollection.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('won and tied boards are labelled', (tester) async {
      final handle = tester.ensureSemantics();
      final boards = [...initial.boards];
      boards[2] = boards[2].copyWith(status: BoardStatus.wonByPlayerOne);
      boards[3] = boards[3].copyWith(status: BoardStatus.tied);
      await tester.pumpWidget(_board(initial.copyWith(boards: boards)));
      expect(find.bySemanticsLabel('Board 3, won by X'), findsOneWidget);
      expect(find.bySemanticsLabel('Board 4, tied'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('haptics and sound: silent on first build, place on a new move, capture on a capture', (tester) async {
      final haptics = _FakeHaptics();
      final sounds = RecordingSoundPlayer();
      final first = repo.makeMove(initial, 0, 0);
      const firstMove = (boardIdx: 0, cellIdx: 0);

      await tester.pumpWidget(_board(first, lastMove: firstMove, haptics: haptics, sounds: sounds));
      expect(haptics.calls, isEmpty);
      expect(sounds.played, isEmpty);

      final second = repo.makeMove(first, 0, 4);
      await tester.pumpWidget(_board(second, lastMove: (boardIdx: 0, cellIdx: 4), haptics: haptics, sounds: sounds));
      await tester.pumpAndSettle();
      expect(haptics.calls, ['place']);
      expect(sounds.played, [SoundEffect.place]);

      // A real placement (4,0) whose board we then mark captured.
      final third = repo.makeMove(second, 4, 0);
      final boards = [...third.boards];
      boards[4] = boards[4].copyWith(status: BoardStatus.wonByPlayerTwo);
      await tester.pumpWidget(
        _board(
          third.copyWith(boards: boards),
          lastMove: (boardIdx: 4, cellIdx: 0),
          haptics: haptics,
          sounds: sounds,
        ),
      );
      await tester.pumpAndSettle();
      expect(haptics.calls, ['place', 'capture']);
      expect(sounds.played, [SoundEffect.place, SoundEffect.capture]);
    });
  });
}

Widget _board(
  GameState game, {
  ({int boardIdx, int cellIdx})? lastMove,
  void Function(int board, int cell)? onMove,
  Haptics? haptics,
  SoundPlayer? sounds,
}) => ProviderScope(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(_prefs),
    if (haptics != null) hapticsProvider.overrideWithValue(haptics),
    if (sounds != null) soundPlayerProvider.overrideWithValue(sounds),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Center(
      child: SizedBox.square(
        dimension: 300,
        child: MetaBoardWidget(game: game, lastMove: lastMove, onMove: onMove),
      ),
    ),
  ),
);
