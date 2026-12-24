import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/achievements_route.dart';
import 'package:suuuperxo/app/banner_placement.dart';
import 'package:suuuperxo/app/banner_space.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/locker_route.dart';
import 'package:suuuperxo/app/nav_shell.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/app/splash_route.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/banner_insets.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_item_screen.dart';
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/mode/presentation/screens/mode_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/how_to_play_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/practice_game_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:suuuperxo/features/progression/presentation/screens/achievements_screen.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzle_screen.dart';
import 'package:suuuperxo/features/puzzles/presentation/screens/puzzles_screen.dart';
import 'package:suuuperxo/features/rooms/domain/invite_link.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/join_room_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/play_together_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/features/setup/presentation/screens/setup_screen.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

// Keyed by code, so a second link replaces the first invitation instead of reusing its state.
Widget _joinRoom(BuildContext _, GoRouterState state) {
  final code = state.pathParameters[JoinRoomRoute.code]!;
  return JoinRoomScreen(key: ValueKey(code), code: code);
}

/// Every page over the tabs keeps clear of the ad banner by itself, so nothing moves while one page replaces another.
GoRouterWidgetBuilder _page(GoRouterWidgetBuilder build) =>
    (context, state) => BannerSpace(placement: bannerPlacementFor(state.matchedLocation), child: build(context, state));

final _rootNavigator = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigator,
  initialLocation: SplashRoute.path,
  routes: [
    GoRoute(path: SplashRoute.path, builder: _page((_, _) => const SplashScreen())),
    GoRoute(path: HowToPlayRoute.path, builder: _page((_, _) => const HowToPlayScreen())),
    GoRoute(path: HowToPlayRoute.practice, builder: _page((_, _) => const PracticeGameScreen())),
    GoRoute(
      path: PuzzleRoute.path,
      builder: _page((_, state) => PuzzleScreen(day: state.extra as DateTime?)),
    ),
    GoRoute(path: '/modes', builder: _page((_, _) => const ModeScreen())),
    GoRoute(path: '/settings', builder: _page((_, _) => const SettingsScreen())),
    GoRoute(path: AchievementsRoute.path, builder: _page((_, _) => const AchievementsScreen())),
    GoRoute(
      path: '/play-together',
      builder: _page(
        (_, state) => PlayTogetherScreen(params: state.extra as PlayTogetherParams? ?? const PlayTogetherParams()),
      ),
    ),
    GoRoute(
      path: RoomRoute.path,
      name: RoomRoute.name,
      builder: _page((_, state) {
        final roomId = state.pathParameters[RoomRoute.roomId]!;
        return RoomScreen(key: ValueKey(roomId), roomId: roomId);
      }),
    ),
    // Invite links arrive with their flavor's prefix; the operating system only hands over this build's own.
    // They open on top of Home, so there is always a screen to go back to.
    for (final path in invitePaths.values)
      GoRoute(
        path: JoinRoomRoute.under(path),
        redirect: (_, state) => state.namedLocation(JoinRoomRoute.name, pathParameters: state.pathParameters),
      ),
    GoRoute(
      path: '/setup',
      builder: _page((_, state) {
        final params = state.extra as SetupParams? ?? const SetupParams();
        return SetupScreen(params: params);
      }),
    ),
    GoRoute(
      path: '/game',
      builder: _page((_, state) {
        final params = state.extra as GameParams? ?? const GameParams();
        return GameScreen(params: params);
      }),
    ),
    GoRoute(
      path: LockerItemRoute.path,
      name: LockerItemRoute.name,
      // A stale or hand-typed id lands back on the Locker instead of an empty screen.
      redirect: (_, state) =>
          cosmeticById(state.pathParameters[LockerItemRoute.itemId] ?? '') == null ? '/locker' : null,
      builder: _page((_, state) => LockerItemScreen(itemId: state.pathParameters[LockerItemRoute.itemId]!)),
    ),
    // Branch order must match NavTab's declaration order.
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => BannerSpace(
        placement: BannerPlacement.top,
        child: NavShell(active: NavTab.values[shell.currentIndex], child: shell),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: NavTab.play.path,
              builder: (_, _) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: JoinRoomRoute.underHome,
                  name: JoinRoomRoute.name,
                  parentNavigatorKey: _rootNavigator,
                  builder: _page(_joinRoom),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: NavTab.puzzles.path, builder: (_, _) => const PuzzlesScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: NavTab.locker.path, builder: (_, _) => const LockerScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: NavTab.me.path, builder: (_, _) => const StatsScreen())],
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) =>
      Scaffold(body: Center(child: Text(context.l10n.routeNotFound(state.uri.toString())))),
);
