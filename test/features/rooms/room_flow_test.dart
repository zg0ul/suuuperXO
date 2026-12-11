import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/presentation/providers/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/play_together_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

late SharedPreferences _prefs;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });
  testWidgets('join previews the rules before claiming a seat and remembers the room', (tester) async {
    final client = _LobbyClient();
    final router = await _mount(tester, () => client);

    await tester.enterText(find.byType(TextField), ' abcd1234 ');
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Join Room'));
    await tester.pumpAndSettle();
    expect(find.text('Speed · 30 seconds per turn'), findsOneWidget);
    expect(client.joinedCode, isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Join Room'));
    await tester.pumpAndSettle();
    expect(client.joinedCode, 'ABCD1234');
    expect(client.activeRoomId, 'joined-room');
    expect(router.routerDelegate.currentConfiguration.last.matchedLocation, '/room/joined-room');
  });

  testWidgets('same-device play navigates without creating a remote client', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var builds = 0;
    final router = await _mount(tester, () {
      builds++;
      return _LobbyClient();
    });

    await tester.tap(find.text('Same Device'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/setup');
    expect(builds, 0);
  });

  testWidgets('a confirmed seat remains reachable when local resume storage fails', (tester) async {
    final client = _LobbyClient(failSave: true);
    final router = await _mount(tester, () => client);

    await tester.enterText(find.byType(TextField), 'ABCD1234');
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Join Room'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Join Room'));
    await tester.pumpAndSettle();

    expect(client.joinedCode, 'ABCD1234');
    expect(router.routerDelegate.currentConfiguration.last.matchedLocation, '/room/joined-room');
  });
}

Future<GoRouter> _mount(WidgetTester tester, RoomClient Function() client) async {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const PlayTogetherScreen()),
      GoRoute(path: '/setup', builder: (_, _) => const SizedBox.shrink()),
      GoRoute(path: RoomRoute.path, name: RoomRoute.name, builder: (_, _) => const SizedBox.shrink()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(_prefs),
        roomClientProvider.overrideWith((ref) async => client()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  return router;
}

class _LobbyClient implements RoomClient {
  _LobbyClient({this.failSave = false});

  final bool failSave;

  @override
  String? activeRoomId;

  String? joinedCode;

  @override
  Future<int?> previewRoom(String code) async => 30;

  @override
  Future<RoomReceipt> joinRoom({required String commandId, required String code}) async {
    joinedCode = code;
    return const RoomReceipt(roomId: 'joined-room', revision: 2, matchId: null, version: null);
  }

  @override
  Future<void> saveActiveRoom(String? roomId) async {
    if (failSave) throw const RoomFailure('local-storage');
    activeRoomId = roomId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
