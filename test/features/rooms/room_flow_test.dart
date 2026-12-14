import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/player_indicator.dart';
import 'package:suuuperxo/features/rooms/application/invite_sharing.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/join_room_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/play_together_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../../support/recording_analytics.dart';
import '../../support/recording_sound_player.dart';
import 'fake_room_client.dart';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<GoRouter> mount(
    WidgetTester tester,
    FakeRoomClient client, {
    String location = '/play-together',
    TimeControl timeControl = const TimeControl.untimed(),
    GameVariant variant = GameVariant.classic,
    List<String>? shared,
    AppAnalytics? analytics,
    bool offline = false,
    Size size = const Size(390, 844),
    double textScale = 1,
    RecordingSoundPlayer? sounds,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    addTearDown(client.close);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
        GoRoute(
          path: '/play-together',
          builder: (_, _) => PlayTogetherScreen(
            params: PlayTogetherParams(variant: variant, timeControl: timeControl),
          ),
        ),
        GoRoute(
          path: JoinRoomRoute.path,
          name: JoinRoomRoute.name,
          builder: (_, state) => JoinRoomScreen(code: state.pathParameters[JoinRoomRoute.code]!),
        ),
        GoRoute(
          path: RoomRoute.path,
          name: RoomRoute.name,
          builder: (_, state) => RoomScreen(roomId: state.pathParameters[RoomRoute.roomId]!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          roomClientProvider.overrideWith(
            (ref) async => offline ? throw const RoomFailure('network-request-failed') : client,
          ),
          if (sounds != null) soundPlayerProvider.overrideWithValue(sounds),
          if (shared != null) inviteSharerProvider.overrideWithValue((text, {origin}) async => shared.add(text)),
          if (analytics != null) appAnalyticsProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp.router(
          theme: AppTheme.theme,
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Mascots animate forever, which pumpAndSettle would wait on.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true, textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  String location(GoRouter router) => router.routerDelegate.currentConfiguration.last.matchedLocation;

  group('joining', () {
    testWidgets('an invite link shows the rules, then takes the seat on one tap', (tester) async {
      final client = FakeRoomClient()..previewSeconds = 30;
      final router = await mount(tester, client, location: '/join/ABCD1234');
      expect(find.text('Speed · 30 seconds per turn'), findsOneWidget);
      expect(client.calls, ['preview ABCD1234']);

      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(client.calls, ['preview ABCD1234', 'join ABCD1234']);
      expect(client.activeRoomId, 'room');
      expect(location(router), '/room/room');
    });

    testWidgets('a pasted message opens the same screen', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client);
      await tester.enterText(find.byType(TextField), 'Play! https://suuuperxo.zg0ul.com/join/abcd1234');
      await tester.pump();
      await tester.ensureVisible(find.text('Join Room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join Room'));
      await tester.pumpAndSettle();
      expect(location(router), '/join/ABCD1234');
    });

    testWidgets('a mistyped code is caught without asking the server', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client);
      await tester.enterText(find.byType(TextField), 'nope');
      await tester.pump();
      await tester.ensureVisible(find.text('Join Room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join Room'));
      await tester.pumpAndSettle();
      expect(find.text('Check the room code and try again.'), findsOneWidget);
      expect(client.calls, isEmpty);
    });

    testWidgets('a broken link explains itself and offers the code field', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client, location: '/join/broken');
      expect(find.text('Check the room code and try again.'), findsOneWidget);
      expect(client.calls, isEmpty);
      await tester.tap(find.text('Enter a Code'));
      await tester.pumpAndSettle();
      expect(location(router), '/play-together');
    });

    testWidgets('a lost reply is retried with the same command', (tester) async {
      final client = FakeRoomClient()..joinFailures = ['unavailable'];
      final router = await mount(tester, client, location: '/join/ABCD1234');
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(client.joinCommands, hasLength(2));
      expect(client.joinCommands.toSet(), hasLength(1));
      expect(location(router), '/room/room');
    });

    testWidgets('the host tapping their own link is sent back to the room', (tester) async {
      final client = FakeRoomClient()
        ..joinFailures = ['forbidden']
        ..activeRoomId = 'mine';
      final router = await mount(tester, client, location: '/join/ABCD1234');
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(find.text('This is your own invite. Send it to a friend instead.'), findsOneWidget);
      await tester.tap(find.text('Back to My Room'));
      await tester.pumpAndSettle();
      expect(location(router), '/room/mine');
    });

    testWidgets('a full room is final, not retryable', (tester) async {
      final client = FakeRoomClient()..joinFailures = ['room_full'];
      await mount(tester, client, location: '/join/ABCD1234');
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(find.text('This room already has two players.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('a confirmed seat stays reachable when it cannot be remembered', (tester) async {
      final client = FakeRoomClient()..failSave = true;
      final router = await mount(tester, client, location: '/join/ABCD1234');
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(location(router), '/room/room');
    });
  });

  group('creating', () {
    testWidgets('Speed on Home preselects a turn timer', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client, timeControl: TimeControl.speed);
      await tester.tap(find.text('Create Room'));
      await tester.pumpAndSettle();
      expect(client.calls, ['create 15']);
      expect(location(router), '/room/room');
    });

    testWidgets('the host shares a message with the link and the code', (tester) async {
      final shared = <String>[];
      final analytics = RecordingAnalytics();
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room', shared: shared, analytics: analytics);
      client.emit(wireRoom(guest: null));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite Friend'));
      await tester.pumpAndSettle();
      expect(analytics.events, ['invite_shared']);
      expect(shared.single, contains('https://suuuperxo.zg0ul.com/join/ABCD1234'));
      expect(shared.single, contains('in the app: ABCD1234'));
    });

    testWidgets('only the host can start, once the friend is in', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(guest: null));
      await tester.pumpAndSettle();
      expect(find.text('Start Match'), findsNothing);
      client.emit(wireRoom(revision: 2));
      await tester.pumpAndSettle();
      expect(find.text('Invite Friend'), findsNothing);
      await tester.tap(find.text('Start Match'));
      await tester.pumpAndSettle();
      expect(client.calls, ['start']);
    });
  });

  testWidgets('a failed connection says so at once instead of spinning', (tester) async {
    await mount(tester, FakeRoomClient(), offline: true);
    await tester.tap(find.text('Create Room'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Private rooms are unavailable right now. Try again.'), findsOneWidget);
    expect(find.text('Create Room'), findsOneWidget);
  });

  group('Reset Rush', () {
    testWidgets('the host picks Reset Rush, and the lobby says so', (tester) async {
      final analytics = RecordingAnalytics();
      final client = FakeRoomClient();
      final router = await mount(tester, client, timeControl: TimeControl.speed, analytics: analytics);
      expect(find.text('The original. Pure strategy.'), findsOneWidget);
      await tester.tap(find.text('Reset Rush'));
      await tester.pumpAndSettle();
      expect(find.text('Capture a board, wipe the rest.'), findsOneWidget);
      await tester.tap(find.text('Create Room'));
      await tester.pumpAndSettle();
      expect(client.createdVariants, [GameVariant.resetRush]);
      expect(client.calls, ['create 15']);
      expect(analytics.events, ['room_created reset_rush turn_15']);
      expect(location(router), '/room/room');

      client.emit(wireRoom(guest: null, turnSeconds: 15, variant: 'reset_rush'));
      await tester.pumpAndSettle();
      expect(find.text('Reset Rush · 15 seconds per turn'), findsOneWidget);
    });

    testWidgets('Home\'s Reset Rush is preselected', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, variant: GameVariant.resetRush);
      await tester.tap(find.text('Create Room'));
      await tester.pumpAndSettle();
      expect(client.createdVariants, [GameVariant.resetRush]);
    });

    testWidgets('a server that cannot open Reset Rush yet says so instead of opening Classic', (tester) async {
      final client = FakeRoomClient()..createFailure = 'unknown_variant';
      final router = await mount(tester, client);
      await tester.tap(find.text('Reset Rush'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Room'));
      await tester.pumpAndSettle();
      expect(find.text('Online rooms can’t play that mode yet. Pick Classic, or try again later.'), findsOneWidget);
      expect(location(router), '/play-together');
    });

    testWidgets('an invitation names the variant', (tester) async {
      final client = FakeRoomClient()
        ..previewSeconds = 30
        ..previewVariant = GameVariant.resetRush;
      await mount(tester, client, location: '/join/ABCD1234');
      expect(find.text('Reset Rush · 30 seconds per turn'), findsOneWidget);
      expect(find.text('Join Game'), findsOneWidget);
    });

    const update = 'This room plays a game mode your app doesn’t have yet. Update suuuperXO to play it.';

    testWidgets('a room this app cannot play asks for an update instead of joining', (tester) async {
      for (final client in [
        FakeRoomClient()..previewFailure = 'unsupported_variant',
        FakeRoomClient()..previewVariant = null,
      ]) {
        await mount(tester, client, location: '/join/ABCD1234');
        expect(find.text(update), findsOneWidget);
        expect(find.text('Join Game'), findsNothing);
        expect(find.text('Can’t join'), findsOneWidget);
        expect(find.text('Retry'), findsNothing);
      }
    });

    testWidgets('the server refusing the seat for the variant asks for an update', (tester) async {
      final client = FakeRoomClient()..joinFailures = ['unsupported_variant'];
      await mount(tester, client, location: '/join/ABCD1234');
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(find.text(update), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('a room in a variant this app does not know is never shown as a board', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client, location: '/room/room');
      // A newer app's board may not even have a shape this build reads.
      client.emit(wireRoom(phase: 'playing', variant: 'gravity', match: {'id': 'm1', 'board': 'whatever'}));
      await tester.pumpAndSettle();
      expect(find.text(update), findsOneWidget);
      expect(find.byType(MetaBoardWidget), findsNothing);
      expect(find.text('Leave Room'), findsNothing, reason: 'a match in progress cannot be left, only resigned');
      expect(tester.takeException(), isNull);

      client.emit(wireRoom(revision: 2, phase: 'finished', variant: 'gravity', match: {'id': 'm1'}));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave Room'));
      await tester.pumpAndSettle();
      expect(client.calls, ['leave']);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(location(router), '/home');
    });

    testWidgets('the match names Reset Rush, and a rematch keeps it', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(
        wireRoom(
          phase: 'playing',
          variant: 'reset_rush',
          match: wireMatch(moves: 'X', turn: 'O', resetRush: (moves: 23, resets: 2, decidedBy: null)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reset Rush'), findsOneWidget);
      expect(find.text('Turn 24'), findsOneWidget, reason: 'cleared marks still count as moves');

      final over = wireMatch(
        boards: ['X', 'X', 'O', 'O', 'open', 'X', 'X', 'X', 'open'],
        winner: 'X',
        outcome: {'reason': 'majority', 'winner': 'X'},
        resetRush: (moves: 41, resets: 6, decidedBy: 'majority'),
      );
      client.emit(wireRoom(revision: 2, phase: 'finished', variant: 'reset_rush', match: over));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      client.emit(
        wireRoom(
          revision: 6,
          phase: 'playing',
          variant: 'reset_rush',
          match: wireMatch(id: 'm2', x: 'guest', o: 'host', resetRush: (moves: 0, resets: 0, decidedBy: null)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reset Rush'), findsOneWidget);
      expect(find.text('Turn 1'), findsOneWidget);
    });

    testWidgets('a Classic match shows no variant name', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch()));
      await tester.pumpAndSettle();
      expect(find.text('Classic'), findsNothing);
    });
  });

  group('in the room', () {
    testWidgets('resigning asks first', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch()));
      await tester.pumpAndSettle();
      expect(find.text('Your turn!'), findsOneWidget);
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resign'));
      await tester.pumpAndSettle();
      expect(client.calls, isEmpty);
      await tester.tap(find.text('Resign'));
      await tester.pumpAndSettle();
      expect(client.calls, ['resign']);
    });

    testWidgets('a resignation is named, and a rematch starts on a clean board', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      final over = wireMatch(outcome: {'reason': 'resign', 'winner': 'X'});
      client.emit(wireRoom(phase: 'finished', match: over));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Your friend resigned.'), findsOneWidget);

      client.emit(wireRoom(revision: 2, phase: 'finished', match: over, votes: ['guest']));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept Rematch'));
      await tester.pumpAndSettle();
      expect(client.calls, ['rematch true']);

      client.emit(
        wireRoom(
          revision: 6,
          phase: 'playing',
          match: wireMatch(id: 'm2', x: 'guest', o: 'host'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your friend resigned.'), findsNothing);
      expect(find.text('Thinking…'), findsOneWidget);
    });

    testWidgets('a match that ends while the room is open plays its jingle', (tester) async {
      final client = FakeRoomClient();
      final sounds = RecordingSoundPlayer();
      await mount(tester, client, location: '/room/room', sounds: sounds);
      client.emit(wireRoom(phase: 'playing', match: wireMatch()));
      await tester.pumpAndSettle();
      client.emit(
        wireRoom(
          revision: 2,
          phase: 'finished',
          match: wireMatch(outcome: {'reason': 'resign', 'winner': 'X'}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Your friend resigned.'), findsOneWidget);
      expect(sounds.played, [SoundEffect.win]);
    });

    testWidgets('a result that was over before the room opened stays quiet', (tester) async {
      // Resume, an invite link or an app restart reopens an old result; its jingle played back then.
      final client = FakeRoomClient();
      final sounds = RecordingSoundPlayer();
      await mount(tester, client, location: '/room/room', sounds: sounds);
      client.emit(
        wireRoom(
          phase: 'finished',
          match: wireMatch(outcome: {'reason': 'resign', 'winner': 'X'}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Your friend resigned.'), findsOneWidget);
      expect(sounds.played, isEmpty);
    });

    testWidgets('the result stays readable after the friend leaves', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client, location: '/room/room');
      final over = wireMatch(outcome: {'reason': 'timeout', 'winner': 'O'});
      client.emit(wireRoom(phase: 'closed', match: over));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Your friend left the room.'), findsOneWidget);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(location(router), '/home');
    });

    testWidgets('leaving goes Home once the server confirms', (tester) async {
      final client = FakeRoomClient();
      final router = await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(guest: null));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Leave Room'));
      await tester.tap(find.text('Leave Room'));
      await tester.pumpAndSettle();
      expect(client.calls, ['leave']);
      expect(location(router), '/room/room');
      client.emit(wireRoom(revision: 6, phase: 'closed', guest: null));
      await tester.pumpAndSettle();
      expect(location(router), '/home');
    });

    testWidgets('a room the server has removed says it closed and is no longer resumable', (tester) async {
      final client = FakeRoomClient()..activeRoomId = 'room';
      final router = await mount(tester, client, location: '/room/room');
      client.fail('room_gone');
      await tester.pumpAndSettle();
      expect(find.text('The room is closed.'), findsOneWidget);
      expect(find.text('Reconnect'), findsNothing);
      expect(client.activeRoomId, isNull);
      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(location(router), '/home');
    });

    testWidgets('a cached board says it is reconnecting and takes no moves', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch()), fromCache: true);
      await tester.pumpAndSettle();
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(find.text('Reconnect'), findsOneWidget);
    });
  });

  group('player colours', () {
    const exo = CosmeticIds.characterExo;
    const ola = CosmeticIds.characterOla;
    const bloo = CosmeticIds.characterBloo;

    ({Color x, Color o}) marks(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(MetaBoardWidget))).read(markColorsProvider);
    List<({String id, Player side})> header(WidgetTester tester) => [
      for (final p in tester.widgetList<PlayerIndicator>(find.byType(PlayerIndicator)))
        (id: p.characterId, side: p.side),
    ];

    testWidgets('a rematch swaps the letters, keeps the colours, and says so until the first move', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch()));
      await tester.pumpAndSettle();
      final before = marks(tester);
      expect(before.x, characterById(exo)!.color);
      expect(find.text("You're X this time"), findsNothing);

      Map<String, Object?> rematch(String moves, String turn) =>
          wireMatch(id: 'm2', x: 'guest', o: 'host', moves: moves, turn: turn);
      client.emit(wireRoom(revision: 2, phase: 'playing', match: rematch('', 'X')));
      await tester.pumpAndSettle();
      expect(marks(tester), (x: before.o, o: before.x));
      expect(header(tester), [(id: exo, side: Player.playerTwo), (id: ola, side: Player.playerOne)]);
      expect(find.text("You're O this time"), findsOneWidget);

      client.emit(wireRoom(revision: 3, phase: 'playing', match: rematch('X', 'O')));
      await tester.pumpAndSettle();
      expect(find.text("You're O this time"), findsOneWidget);

      client.emit(wireRoom(revision: 4, phase: 'playing', match: rematch('XO', 'X')));
      await tester.pumpAndSettle();
      expect(find.text("You're O this time"), findsNothing);
    });

    testWidgets('both mascots come from the room, so the two phones show the same pair', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch(), hostCharacter: ola, guestCharacter: bloo));
      await tester.pumpAndSettle();
      expect(header(tester), [(id: ola, side: Player.playerOne), (id: bloo, side: Player.playerTwo)]);
      expect(marks(tester), (x: characterById(ola)!.color, o: characterById(bloo)!.color));
    });

    testWidgets('the same mascot twice still gives two colours, and mine is its own', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      client.emit(wireRoom(phase: 'playing', match: wireMatch(), hostCharacter: exo, guestCharacter: exo));
      await tester.pumpAndSettle();
      expect(marks(tester), (x: characterById(exo)!.color, o: characterById(exo)!.rivalColor));
    });

    testWidgets('a mascot this app does not know becomes a stand-in and never blocks the match', (tester) async {
      final client = FakeRoomClient();
      await mount(tester, client, location: '/room/room');
      for (final (revision, odd) in <(int, Object?)>[(1, 'character.from_the_future'), (2, 42), (3, null)]) {
        client.emit(wireRoom(revision: revision, phase: 'playing', match: wireMatch(), guestCharacter: odd));
        await tester.pumpAndSettle();
        expect(header(tester).last.id, ola, reason: '$odd');
      }
    });

    testWidgets('creating and joining send my mascot, and the invitation shows the host\'s', (tester) async {
      await prefs.setString('loadout.character', ola);
      final client = FakeRoomClient()..previewCharacter = bloo;
      final analytics = RecordingAnalytics();
      await mount(tester, client, location: '/join/ABCD1234', analytics: analytics);
      expect(
        [
          for (final c in tester.widgetList<CharacterView>(find.byType(CharacterView)))
            (id: c.characterId, side: c.side),
        ],
        [(id: bloo, side: Player.playerOne), (id: ola, side: Player.playerTwo)],
      );
      await tester.tap(find.text('Join Game'));
      await tester.pumpAndSettle();
      expect(client.characters, [ola]);
      expect(analytics.events, ['room_joined']);

      final hosting = FakeRoomClient();
      await tester.pumpWidget(const SizedBox());
      await mount(tester, hosting, analytics: analytics);
      await tester.tap(find.text('Create Room'));
      await tester.pumpAndSettle();
      expect(hosting.characters, [ola]);
      expect(analytics.events, ['room_joined', 'room_created classic untimed']);
    });
  });

  group('no overflow at 320x568 and 1.3x text', () {
    final over = wireMatch(outcome: {'reason': 'timeout', 'winner': 'O'});
    final rooms = {
      'lobby': wireRoom(guest: null),
      'ready': wireRoom(),
      'match': wireRoom(phase: 'playing', match: wireMatch()),
      'reset rush match': wireRoom(
        phase: 'playing',
        variant: 'reset_rush',
        turnSeconds: 30,
        match: wireMatch(resetRush: (moves: 4, resets: 1, decidedBy: null)),
      ),
      'unknown variant': wireRoom(phase: 'finished', variant: 'gravity', match: {'id': 'm1'}),
      'result': wireRoom(phase: 'finished', match: over, votes: ['guest']),
    };
    for (final MapEntry(key: name, value: room) in rooms.entries) {
      testWidgets(name, (tester) async {
        final client = FakeRoomClient();
        await mount(tester, client, location: '/room/room', size: const Size(320, 568), textScale: 1.3);
        client.emit(room, fromCache: name == 'match');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 4));
        expect(tester.takeException(), isNull);
      });
    }
    for (final path in ['/play-together', '/join/ABCD1234', '/join/broken']) {
      testWidgets(path, (tester) async {
        await mount(tester, FakeRoomClient(), location: path, size: const Size(320, 568), textScale: 1.3);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
