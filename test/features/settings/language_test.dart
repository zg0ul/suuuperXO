import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_language.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/ads/ad_config.dart';
import 'package:suuuperxo/features/ads/ad_gateway.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/settings/application/app_icon_controller.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

class _NoIcons implements AppIconService {
  @override
  Future<AppIcon?> current() async => null;

  @override
  Future<void> change(AppIcon next) async {}
}

class _NoConsent implements AdGateway {
  @override
  Future<AdStart> initialize({required bool Function() mayStart}) async => AdStart.allowed;
  @override
  Future<LoadedInterstitial?> loadInterstitial(String unitId) async => null;
  @override
  Future<bool> privacyOptionsRequired() async => false;
  @override
  Future<bool> showPrivacyOptions() async => true;
}

Future<SharedPreferences> _prefs([Map<String, Object> stored = const {}]) async {
  SharedPreferences.setMockInitialValues(stored);
  return SharedPreferences.getInstance();
}

/// Settings inside an app that takes its locale from [appLanguageProvider], as `main.dart` does.
Future<void> _pumpSettings(WidgetTester tester, SharedPreferences prefs, {Locale phone = const Locale('en')}) async {
  tester.platformDispatcher.localesTestValue = [phone];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appIconServiceProvider.overrideWithValue(_NoIcons()),
        adGatewayProvider.overrideWithValue(_NoConsent()),
        adConfigProvider.overrideWithValue(AdConfig.forFlavor('prod', TargetPlatform.android)),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          theme: AppTheme.theme,
          locale: ref.watch(appLanguageProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

TextDirection _direction(WidgetTester tester) => Directionality.of(tester.element(find.byType(SettingsScreen)));

void main() {
  testWidgets('a popup dims the screen behind it enough to stand out', (tester) async {
    await _pumpSettings(tester, await _prefs());
    await _tap(tester, 'Delete online data');
    expect(tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).last.color, AppTheme.scrim);
  });

  testWidgets('Settings scrolls behind the home indicator and still ends above it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await _pumpSettings(tester, await _prefs());
    expect(tester.getRect(find.byType(ListView)).bottom, 700);

    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final version = find.ancestor(of: find.text('1.1.0'), matching: find.byType(StickerCard)).first;
    expect(tester.getRect(version).bottom, lessThanOrEqualTo(700 - 34));
  });

  testWidgets('picking Arabic in Settings turns the app Arabic, right to left, and remembers it', (tester) async {
    final prefs = await _prefs();
    await _pumpSettings(tester, prefs);
    expect(find.text('LANGUAGE'), findsOneWidget);

    await _tap(tester, 'العربية');
    expect(find.text('اللغة'), findsOneWidget, reason: 'the section title is now Arabic');
    expect(_direction(tester), TextDirection.rtl);
    expect(prefs.getString(AppLanguageNotifier.storageKey), 'ar');

    await _tap(tester, 'English');
    expect(find.text('LANGUAGE'), findsOneWidget);
    expect(_direction(tester), TextDirection.ltr);
    expect(prefs.getString(AppLanguageNotifier.storageKey), 'en');
  });

  testWidgets('a picked language beats the phone, and Phone default hands back to it', (tester) async {
    final prefs = await _prefs({AppLanguageNotifier.storageKey: 'en'});
    await _pumpSettings(tester, prefs, phone: const Locale('ar'));
    expect(find.text('LANGUAGE'), findsOneWidget, reason: 'English was picked, though the phone is Arabic');

    await _tap(tester, 'Phone default');
    expect(find.text('اللغة'), findsOneWidget, reason: 'now following the Arabic phone');
    expect(prefs.containsKey(AppLanguageNotifier.storageKey), isFalse);
  });

  test('a stored language the app no longer has, or a wrong type, follows the phone', () async {
    for (final stored in <Object>['fr', 7]) {
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await _prefs({AppLanguageNotifier.storageKey: stored})),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(appLanguageProvider), isNull, reason: '$stored');
    }
  });
}
