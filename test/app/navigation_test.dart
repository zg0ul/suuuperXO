import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/router.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/mode/presentation/screens/mode_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/coached_game_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/how_to_play_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/practice_game_screen.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/join_room_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/features/setup/presentation/screens/setup_screen.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

import '../features/rooms/fake_room_client.dart';

/// Runs the app's real router: the animation direction depends on the actual page stack.
void main() {
  Future<void> mount(WidgetTester tester, String location) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = FakeRoomClient();
    addTearDown(client.close);
    appRouter.go(location);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          roomClientProvider.overrideWith((ref) async => client),
        ],
        child: MaterialApp.router(
          theme: AppTheme.theme.copyWith(platform: TargetPlatform.iOS),
          routerConfig: appRouter,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Going back slides the old screen out to the right; going forward would slide the new one in from there.
  Future<void> expectSlidesBack(WidgetTester tester, {required Type from, required Type to}) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(from), findsOneWidget, reason: 'the old screen should still be sliding out');
    expect(tester.getTopLeft(find.byType(from)).dx, greaterThan(0));
    expect(tester.getTopLeft(find.byType(to)).dx, lessThanOrEqualTo(0));
    await tester.pumpAndSettle();
    expect(find.byType(from), findsNothing);
    expect(find.byType(to), findsOneWidget);
  }

  final back = find.byIcon(Icons.chevron_left_rounded);

  testWidgets('Home opens How to play, which opens a practice game; each goes back to the one before', (tester) async {
    await mount(tester, '/home');
    await tester.ensureVisible(find.text('How to play'));
    await tester.tap(find.text('How to play'));
    await tester.pumpAndSettle();
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    for (final rule in [
      'Win a small board',
      'Your cell sends them',
      'Finished board? Free move',
      'Win the big board',
    ]) {
      await tester.scrollUntilVisible(find.text(rule), 100);
      expect(find.text(rule), findsOneWidget);
    }

    await tester.tap(find.textContaining('Practice with'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeGameScreen), findsOneWidget);
    expect(find.byType(CoachedGameScreen), findsOneWidget);
    expect(find.text('Practice game'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await expectSlidesBack(tester, from: PracticeGameScreen, to: HowToPlayScreen);
    await tester.tap(back);
    await expectSlidesBack(tester, from: HowToPlayScreen, to: HomeScreen);
  });

  testWidgets('the gear on Me opens Settings, which opens How to play; each goes back', (tester) async {
    await mount(tester, '/me');
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text('How to play'));
    await tester.pumpAndSettle();
    await tester.tap(back);
    await expectSlidesBack(tester, from: HowToPlayScreen, to: SettingsScreen);
    await tester.tap(back);
    await expectSlidesBack(tester, from: SettingsScreen, to: StatsScreen);
  });

  testWidgets('the coins keep the same place and size on every tab', (tester) async {
    await mount(tester, '/home');
    final rects = <String, Rect>{};
    for (final tab in NavTab.values) {
      appRouter.go(tab.path);
      await tester.pumpAndSettle();
      rects[tab.name] = tester.getRect(find.byType(CoinPill));
    }
    expect(rects.values.toSet(), hasLength(1), reason: '$rects');
  });

  testWidgets('tabs scroll behind the bar, and their last item can be scrolled clear of it', (tester) async {
    await mount(tester, '/locker');
    final bar = tester.getRect(find.byType(BottomNavWidget));
    final list = find.descendant(of: find.byType(LockerScreen), matching: find.byType(CustomScrollView));
    expect(tester.getRect(list).bottom, greaterThan(bar.top));
    await tester.tap(find.text('Boards'));
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Synthwave')).bottom, lessThan(bar.top));
  });

  testWidgets('a try-on survives opening the item, and comes off when the Locker is left', (tester) async {
    await mount(tester, '/locker');
    await tester.tap(find.text('Puff'));
    await tester.pumpAndSettle();
    expect(find.text('Puff'), findsNWidgets(2), reason: 'its tile and the preview');

    await tester.tap(find.byIcon(Icons.open_in_full_rounded));
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Puff'), findsNWidgets(2));

    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Locker'));
    await tester.pumpAndSettle();
    expect(find.text('Puff'), findsOneWidget);
    expect(find.text('Exo'), findsNWidgets(2));
  });

  testWidgets('back from setup returns to the Play tab', (tester) async {
    await mount(tester, '/home');
    await tester.ensureVisible(find.text('Two players'));
    await tester.tap(find.text('Two players'));
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
    await tester.tap(back);
    await expectSlidesBack(tester, from: SetupScreen, to: HomeScreen);
  });

  testWidgets('the picked mode and clock show on the Play tab and start the match', (tester) async {
    await mount(tester, '/home');
    expect(find.text('No timer'), findsOneWidget);
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(find.byType(ModeScreen), findsOneWidget);
    await tester.tap(find.text('Reset Rush'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('15s per turn'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15s per turn'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await expectSlidesBack(tester, from: ModeScreen, to: HomeScreen);
    expect(find.text('Reset Rush'), findsOneWidget);
    expect(find.text('15s per turn'), findsOneWidget);
    await tester.ensureVisible(find.text('Two players'));
    await tester.tap(find.text('Two players'));
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(find.text('Reset Rush · 15s'), findsOneWidget);
  });

  testWidgets('only the picked mode is ticked and shows its rules', (tester) async {
    await mount(tester, '/modes');
    expect(find.text('Win three small boards in a line.'), findsOneWidget);
    expect(find.textContaining('every open board is wiped'), findsNothing);
    // One tick for the mode, one for the clock.
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    await tester.tap(find.text('Reset Rush'));
    await tester.pumpAndSettle();
    expect(find.text('Win three small boards in a line.'), findsNothing);
    expect(find.textContaining('every open board is wiped'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
  });

  testWidgets('a running match opens the menu on back, and quitting slides back to Home', (tester) async {
    await mount(tester, '/home');
    await tester.ensureVisible(find.text('Two players'));
    await tester.tap(find.text('Two players'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(SetupScreen, skipOffstage: false), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    await tester.tap(find.text('Quit to Menu'));
    await expectSlidesBack(tester, from: GameScreen, to: HomeScreen);
  });

  for (final prefix in ['', '/staging', '/dev']) {
    testWidgets('a $prefix/join link opens above Home', (tester) async {
      await mount(tester, '$prefix/join/ABCD1234');
      expect(tester.widget<JoinRoomScreen>(find.byType(JoinRoomScreen)).code, 'ABCD1234');
      await tester.tap(back);
      await expectSlidesBack(tester, from: JoinRoomScreen, to: HomeScreen);
    });
  }

  testWidgets('leaving a room reached from a link slides back to Home', (tester) async {
    await mount(tester, '/join/ABCD1234');
    await tester.tap(find.text('Join Game'));
    await tester.pumpAndSettle();
    expect(find.byType(RoomScreen), findsOneWidget);
    expect(find.byType(JoinRoomScreen, skipOffstage: false), findsNothing);
    appRouter.go('/home');
    await expectSlidesBack(tester, from: RoomScreen, to: HomeScreen);
  });

  testWidgets('a typed code opens the invitation, and back returns to the code field', (tester) async {
    await mount(tester, '/home');
    await tester.ensureVisible(find.text('Friend online'));
    await tester.tap(find.text('Friend online'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ABCD1234');
    await tester.pump();
    await tester.ensureVisible(find.text('Join Room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join Room'));
    await tester.pumpAndSettle();
    expect(find.byType(JoinRoomScreen), findsOneWidget);
    expect(GoRouter.of(tester.element(find.byType(JoinRoomScreen))).canPop(), isTrue);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });
}
