import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/tutorial_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';

part 'splash_screen_parts/splash_logo.dart';

class SplashScreen extends HookConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showTutorial = useState(false);

    useEffect(() {
      final t = Timer(const Duration(milliseconds: 2200), () {
        // Returning players skip the tutorial; read (not watch) so finishing it can't re-trigger this.
        if (ref.read(onboardingDoneProvider)) {
          context.go('/home');
        } else {
          showTutorial.value = true;
        }
      });
      return t.cancel;
    }, const []);

    if (!showTutorial.value) {
      return _SplashLogo();
    }

    return TutorialScreen(
      onDone: () {
        ref.read(onboardingDoneProvider.notifier).complete();
        ref.read(appAnalyticsProvider).onboardingComplete();
        context.go('/home');
      },
    );
  }
}
