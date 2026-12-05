import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/features/mode/presentation/screens/mode_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/play_together_screen.dart';
import 'package:suuuperxo/features/rooms/presentation/screens/room_screen.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/features/setup/presentation/screens/setup_screen.dart';
import 'package:suuuperxo/features/shop/presentation/screens/shop_screen.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    GoRoute(
      path: '/play-together',
      builder: (_, state) => PlayTogetherScreen(localMode: state.extra as GameMode? ?? GameMode.classic),
    ),
    GoRoute(
      path: RoomRoute.path,
      name: RoomRoute.name,
      builder: (_, state) => RoomScreen(roomId: state.pathParameters[RoomRoute.roomId]!),
    ),
    GoRoute(
      path: '/setup',
      builder: (_, state) {
        final params = state.extra as SetupParams? ?? const SetupParams(mode: GameMode.classic);
        return SetupScreen(params: params);
      },
    ),
    GoRoute(
      path: '/game',
      builder: (_, state) {
        final params = state.extra as GameParams? ?? const GameParams();
        return GameScreen(params: params);
      },
    ),
    GoRoute(path: '/modes', builder: (_, _) => const ModeScreen()),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    GoRoute(path: '/shop', builder: (_, _) => const ShopScreen()),
    GoRoute(path: '/stats', builder: (_, _) => const StatsScreen()),
  ],
  errorBuilder: (context, state) =>
      Scaffold(body: Center(child: Text(context.l10n.routeNotFound(state.uri.toString())))),
);
