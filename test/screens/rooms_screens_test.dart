import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/join_room_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/play_together_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../features/rooms/fake_room_client.dart';

Future<void> _loadBundledFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest) {
    final loader = FontLoader((entry as Map<String, dynamic>)['family'] as String);
    for (final font in entry['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load((font as Map<String, dynamic>)['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _shoot(
  WidgetTester tester,
  String name,
  Widget screen, {
  Map<String, Object?>? room,
  bool fromCache = false,
  List<String> joinFailures = const [],
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final client = FakeRoomClient()
    ..previewSeconds = 30
    ..joinFailures = [...joinFailures];
  addTearDown(client.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        roomClientProvider.overrideWith((ref) async => client),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RepaintBoundary(key: const ValueKey('shot'), child: screen),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  if (room != null) client.emit(room, fromCache: fromCache);
  if (joinFailures.isNotEmpty) {
    await tester.tap(find.text('Join Game'));
    await tester.pump();
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('build/screens/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadBundledFonts);

  group('screenshots', () {
    const moves =
        'XXXOO..O.X.OO.X...O.X.O......X.O..X.'
        'OXXXOO..OX.........O.........X..O....';
    const boards = ['X', 'open', 'open', 'open', 'open', 'open', 'open', 'open', 'open'];
    const room = RoomScreen(roomId: 'room');
    final playing = wireMatch(moves: moves, boards: boards);

    testWidgets('play', (t) => _shoot(t, 'rooms_play', const PlayTogetherScreen()));
    testWidgets('join', (t) => _shoot(t, 'rooms_join', const JoinRoomScreen(code: 'ABCD1234')));
    testWidgets(
      'join failed',
      (t) => _shoot(t, 'rooms_join_full', const JoinRoomScreen(code: 'ABCD1234'), joinFailures: ['room_full']),
    );
    testWidgets('lobby', (t) => _shoot(t, 'rooms_lobby', room, room: wireRoom(guest: null)));
    testWidgets('ready', (t) => _shoot(t, 'rooms_ready', room, room: wireRoom()));
    testWidgets(
      'match',
      (t) => _shoot(
        t,
        'rooms_match',
        room,
        room: wireRoom(phase: 'playing', match: playing),
      ),
    );
    testWidgets(
      'match as O',
      (t) => _shoot(
        t,
        'rooms_match_as_o',
        room,
        room: wireRoom(
          phase: 'playing',
          match: wireMatch(x: 'guest', o: 'host', moves: moves, boards: boards, turn: 'O'),
        ),
      ),
    );
    testWidgets(
      'offline',
      (t) => _shoot(
        t,
        'rooms_offline',
        room,
        room: wireRoom(phase: 'playing', match: playing),
        fromCache: true,
      ),
    );
    testWidgets(
      'result',
      (t) => _shoot(
        t,
        'rooms_result',
        room,
        room: wireRoom(
          phase: 'finished',
          votes: ['guest'],
          match: wireMatch(moves: moves, boards: boards, outcome: {'reason': 'resign', 'winner': 'X'}),
        ),
      ),
    );
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
