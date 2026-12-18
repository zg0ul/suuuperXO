import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/feedback/reset_effect.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/reset_shockwave.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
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

BoardState _board(String cells, [BoardStatus status = BoardStatus.active]) => BoardState(
  cells: [
    for (final c in cells.split(''))
      CellState(owner: c == 'X' ? Player.playerOne : (c == 'O' ? Player.playerTwo : null)),
  ],
  status: status,
);

/// X to play the top right cell of the top left board, which captures it. Board 1 is open with marks, board 2 is
/// tied and board 3 is O's: the capture wipes 1 and 2 (and the empty ones) and keeps 3.
GameState _beforeCapture(GameVariant variant) => GameState.initial(variant: variant).copyWith(
  boards: [
    _board('XX.O.....'),
    _board('XO.O.....'),
    _board('XOXXOOOXX', BoardStatus.tied),
    _board('OOOXX....', BoardStatus.wonByPlayerTwo),
    for (var i = 4; i < 9; i++) _board('.........'),
  ],
  currentPlayer: Player.playerOne,
  nextBoardIndex: 0,
  moveCount: 20,
);

const _before = (boardIdx: 1, cellIdx: 0);
const _capture = (boardIdx: 0, cellIdx: 2);

late SharedPreferences _prefs;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });
  final repo = GameRepository();
  final before = _beforeCapture(GameVariant.resetRush);
  final after = repo.makeMove(before, _capture.boardIdx, _capture.cellIdx);

  group('resetEffect', () {
    test('a capture that wipes: the captured board, the cleared boards and the wiped marks', () {
      expect(after.resets, 1, reason: 'the fixture must wipe');
      final effect = resetEffect(previous: before, next: after)!;
      expect(effect.captured, 0);
      expect(effect.capturer, Player.playerOne);
      expect(effect.resets, 1);
      expect(effect.cleared, [1, 2, 4, 5, 6, 7, 8]);
      expect(effect.ghosts, hasLength(3 + 9));
      expect(effect.ghosts.first, (board: 1, cell: 0, owner: Player.playerOne));
      expect(effect.ghosts.where((g) => g.board == 3), isEmpty, reason: 'captured boards stay');
    });

    test('nothing for a first build, a Classic capture, an undo or a repeated state', () {
      expect(resetEffect(previous: null, next: after), isNull);
      final classic = _beforeCapture(GameVariant.classic);
      expect(resetEffect(previous: classic, next: repo.makeMove(classic, 0, 2)), isNull);
      expect(resetEffect(previous: after, next: before), isNull);
      expect(resetEffect(previous: after, next: after), isNull);
    });

    test('a capture that ends the game wipes nothing', () {
      final boards = [...before.boards];
      boards[3] = _board('XXX......', BoardStatus.wonByPlayerOne);
      boards[6] = _board('XXX......', BoardStatus.wonByPlayerOne);
      final winning = before.copyWith(boards: boards);
      final won = repo.makeMove(winning, 0, 2);
      expect(won.result, GameResult.wonByPlayerOne);
      expect(resetEffect(previous: winning, next: won), isNull);
    });
  });

  group('ResetTiming', () {
    test('the wave reaches nearer boards first, all within its travel', () {
      final hits = [for (var b = 0; b < 9; b++) ResetTiming.hitAt(4, b)];
      for (final hit in hits) {
        expect(hit, inInclusiveRange(ResetTiming.waveStart, ResetTiming.waveStart + ResetTiming.waveTravel));
      }
      expect(hits[1], lessThan(hits[0]), reason: 'an edge board before a corner board');
      final corner = ResetTiming.hitAt(0, 8);
      expect([for (var b = 0; b < 9; b++) ResetTiming.hitAt(0, b)].every((hit) => hit <= corner), isTrue);
      expect(
        ResetTiming.hitAt(0, 8, dx: 1 / 3, dy: 1 / 3),
        greaterThan(corner),
        reason: 'its far cells come later',
      );
    });

    test('hitAt is where waveRadius gets to', () {
      final t = ResetTiming.hitAt(0, 5);
      expect(ResetTiming.waveRadius(t), closeTo(const Offset(2, 1).distance, 1e-6));
    });

    test('the whole effect fits in the budget', () {
      const last = ResetTiming.waveStart + ResetTiming.waveTravel;
      expect(last + ResetTiming.settle, lessThanOrEqualTo(1.0));
      expect(last + ResetTiming.dissolve, lessThanOrEqualTo(1.0));
      expect(ResetTiming.total.inMilliseconds, inInclusiveRange(700, 950));
    });
  });

  group('MetaBoardWidget wipe', () {
    late _FakeHaptics haptics;
    late RecordingSoundPlayer sounds;
    late List<Object?> announcements;
    setUp(() {
      haptics = _FakeHaptics();
      sounds = RecordingSoundPlayer();
      announcements = [];
    });

    Widget board(
      GameState game,
      ({int boardIdx, int cellIdx}) lastMove, {
      void Function(int, int)? onMove,
      bool reducedMotion = false,
    }) => ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(_prefs),
        hapticsProvider.overrideWithValue(haptics),
        soundPlayerProvider.overrideWithValue(sounds),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: Center(
          child: SizedBox.square(
            dimension: 300,
            child: MetaBoardWidget(game: game, lastMove: lastMove, onMove: onMove),
          ),
        ),
      ),
    );

    Future<void> listenForAnnouncements(WidgetTester tester) async {
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
        message,
      ) async {
        announcements.add(message);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
      );
    }

    String announced() => '$announcements';

    testWidgets('plays over a live board: overlay, heavy hit at the wave, then gone', (tester) async {
      await listenForAnnouncements(tester);
      final moves = <(int, int)>[];
      await tester.pumpWidget(board(before, _before, onMove: (b, c) => moves.add((b, c))));
      await tester.pumpWidget(board(after, _capture, onMove: (b, c) => moves.add((b, c))));

      expect(find.byType(ResetShockwave), findsOneWidget);
      expect(haptics.calls, ['capture'], reason: 'the capture clicks at once; the wave has not left yet');
      expect(announced(), contains(AppLocalizationsEn().resetAnnouncement));

      await tester.pump(const Duration(milliseconds: 250));
      expect(haptics.calls, ['capture'], reason: 'the big mark has not landed yet');
      await tester.pump(const Duration(milliseconds: 150));
      expect(haptics.calls, ['capture', 'reset']);
      expect(sounds.played, [SoundEffect.capture, SoundEffect.reset]);

      // Mid-effect, the next player can already play in a wiped board.
      await tester.tap(find.byKey(const ValueKey('b1c0')));
      expect(moves, [(1, 0)]);

      await tester.pump(ResetTiming.total);
      expect(find.byType(ResetShockwave), findsNothing);
      expect(haptics.calls, ['capture', 'reset'], reason: 'one hit per wipe');
    });

    testWidgets('a Classic capture keeps today\'s effects only', (tester) async {
      final classic = _beforeCapture(GameVariant.classic);
      await tester.pumpWidget(board(classic, _before));
      await tester.pumpWidget(board(repo.makeMove(classic, 0, 2), _capture));
      expect(find.byType(ResetShockwave), findsNothing);
      await tester.pumpAndSettle();
      expect(haptics.calls, ['capture']);
      expect(sounds.played, [SoundEffect.capture]);
    });

    testWidgets('an undo during the wipe drops it', (tester) async {
      await tester.pumpWidget(board(before, _before));
      await tester.pumpWidget(board(after, _capture));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(board(before, _before));
      expect(find.byType(ResetShockwave), findsNothing);
      await tester.pumpAndSettle();
      expect(haptics.calls, isNot(contains('reset')), reason: 'the wipe it belonged to was taken back');
    });

    testWidgets('reduced motion: no shockwave, but the hit, the sound and the announcement', (tester) async {
      await listenForAnnouncements(tester);
      await tester.pumpWidget(board(before, _before, reducedMotion: true));
      await tester.pumpWidget(board(after, _capture, reducedMotion: true));
      expect(find.byType(ResetShockwave), findsNothing);
      expect(haptics.calls, ['capture', 'reset']);
      expect(sounds.played, [SoundEffect.capture, SoundEffect.reset]);
      expect(announced(), contains(AppLocalizationsEn().resetAnnouncement));
      await tester.pumpAndSettle();
    });
  });
}
