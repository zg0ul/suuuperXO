import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/coached_game_screen.dart';

/// The coached game, opened from How to play. Starts a fresh match, goes back when the player leaves, and Home
/// once they have seen every rule and want a real game.
class PracticeGameScreen extends HookConsumerWidget {
  const PracticeGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final started = useState(false);

    useEffect(() {
      // Effects run during build; starting the match changes a provider, so it waits for the frame.
      scheduleMicrotask(() {
        if (!context.mounted) return;
        CoachedGameScreen.start(ref.read(gameControllerProvider.notifier));
        started.value = true;
      });
      return null;
    }, const []);

    if (!started.value) return const ColoredBox(color: AppTheme.canvas, child: SizedBox.expand());
    return CoachedGameScreen(onLeave: () => leaveScreen(context), onPlayForReal: () => context.go('/home'));
  }
}
