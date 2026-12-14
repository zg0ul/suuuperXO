import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/backdrop_blob.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';

part 'splash_screen_parts/splash_logo.dart';

/// The logo, then Home for a returning player, or the welcome choice for a new one.
class SplashScreen extends HookConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final welcome = useState(false);

    useEffect(() {
      final t = Timer(const Duration(milliseconds: 2200), () {
        // Read (not watch), so answering the welcome can't re-trigger this.
        if (ref.read(onboardingDoneProvider)) {
          context.go('/home');
        } else {
          welcome.value = true;
        }
      });
      return t.cancel;
    }, const []);

    if (!welcome.value) return const _SplashLogo();

    // Either answer counts: the welcome does not come back, and How to play stays on Home and in Settings.
    void complete() {
      ref.read(onboardingDoneProvider.notifier).complete();
      ref.read(appAnalyticsProvider).onboardingComplete();
    }

    return WelcomeScreen(
      onLearn: () {
        complete();
        // Back from the rules lands on Home: nothing sits under them.
        context.go(HowToPlayRoute.path);
      },
      onPlay: () {
        complete();
        context.go('/home');
      },
    );
  }
}
