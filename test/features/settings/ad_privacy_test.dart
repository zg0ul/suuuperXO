import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/settings/application/app_icon_controller.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _NoIcons implements AppIconService {
  @override
  Future<AppIcon?> current() async => null;

  @override
  Future<void> change(AppIcon next) async {}
}

class _Consent implements AdGateway {
  _Consent({required this.required});
  final bool required;
  int shown = 0;

  @override
  Future<AdStart> initialize({required bool Function() mayStart}) async => AdStart.allowed;
  @override
  Future<LoadedInterstitial?> loadInterstitial(String unitId) async => null;
  @override
  Future<bool> privacyOptionsRequired() async => required;
  @override
  Future<bool> showPrivacyOptions() async {
    shown++;
    return true;
  }
}

Future<void> _pump(WidgetTester tester, _Consent consent, {AdConfig? config, bool played = true}) async {
  SharedPreferences.setMockInitialValues({InterstitialController.matchFinishedKey: played});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appIconServiceProvider.overrideWithValue(_NoIcons()),
        adGatewayProvider.overrideWithValue(consent),
        adConfigProvider.overrideWithValue(config ?? AdConfig.forFlavor('prod', TargetPlatform.android)),
      ],
      child: MaterialApp(
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
  await container.read(adsStartedProvider.notifier).onScreen(menu: true);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('where consent requires it, Settings reopens the ad privacy choices', (tester) async {
    final consent = _Consent(required: true);
    await _pump(tester, consent);
    await tester.ensureVisible(find.text('Ad privacy choices'));
    await tester.tap(find.text('Ad privacy choices'));
    await tester.pumpAndSettle();
    expect(consent.shown, 1);
  });

  testWidgets('before the first finished match, opening Settings starts no ads and shows no ad privacy row', (
    tester,
  ) async {
    await _pump(tester, _Consent(required: true), played: false);
    expect(find.text('Ad privacy choices'), findsNothing);
  });

  testWidgets('elsewhere the ad privacy row is hidden', (tester) async {
    await _pump(tester, _Consent(required: false));
    expect(find.text('Ad privacy choices'), findsNothing);
  });
}
