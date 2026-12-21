import 'dart:async';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_language.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/banner_placement.dart';
import 'package:suuuperxo/app/router.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/legal/font_licenses.dart';
import 'package:suuuperxo/core/telemetry/crash_reporting.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/ads/presentation/widgets/ad_banner_frame.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/l10n/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Space Grotesk / JetBrains Mono (older screens) are bundled in assets/google_fonts; nothing is fetched at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  registerFontLicenses();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light),
  );
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      soundPlayerProvider.overrideWithValue(AudioplayersSoundPlayer()),
    ],
  );
  // Listened to for the app's lifetime, so turning Sound effects off frees the audio players straight away.
  container.listen(soundsProvider, (_, _) {});
  // Not awaited: Firebase/Crashlytics setup must never delay the first frame or offline play.
  unawaited(initTelemetry());
  // Not awaited: the ownership check must never delay the first frame. It starts now so a paid mascot or board shows
  // as early as possible; it asks Apple's record on the phone, and offline play never waits on it or on RevenueCat.
  unawaited(container.read(storeEntitlementsProvider.notifier).ready);
  // Coming back from the background: a refund or an Ask to Buy approval may have happened meanwhile.
  AppLifecycleListener(onShow: () => unawaited(container.read(storeEntitlementsProvider.notifier).sync()));
  // Ads start on a menu, after the player's first finished match (see AdsStartedNotifier), never over a match.
  appRouter.routerDelegate.addListener(() {
    final placement = bannerPlacementFor(currentLocation(appRouter.routerDelegate.currentConfiguration));
    unawaited(container.read(adsStartedProvider.notifier).onScreen(menu: placement == BannerPlacement.top));
  });
  runApp(UncontrolledProviderScope(container: container, child: const SuuuperXOApp()));
}

class SuuuperXOApp extends ConsumerWidget {
  const SuuuperXOApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      // Null follows the phone; English is the fallback for languages the app lacks (see l10n.yaml).
      locale: ref.watch(appLanguageProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: appRouter,
      // One banner for the whole app: on top on menus, at the bottom in a match, none in onboarding.
      builder: (context, child) => ListenableBuilder(
        listenable: appRouter.routerDelegate,
        builder: (context, _) {
          final placement = bannerPlacementFor(currentLocation(appRouter.routerDelegate.currentConfiguration));
          // Under a match the strip wears the board theme's screen colour; on menus, the app's.
          return Consumer(
            builder: (context, ref, _) => AdBannerFrame(
              placement: placement,
              color: placement == BannerPlacement.bottom
                  ? ref.watch(equippedBoardThemeProvider).screen
                  : AppTheme.canvas,
              child: child!,
            ),
          );
        },
      ),
    );
  }
}
