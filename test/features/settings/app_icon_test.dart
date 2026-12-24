import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/settings/application/app_icon_controller.dart';
import 'package:suuuperxo/features/settings/data/platform_app_icon_service.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class _FakeIcons implements AppIconService {
  _FakeIcons(this.icon, {this.refuses = false});
  AppIcon? icon;
  final bool refuses;

  @override
  Future<AppIcon?> current() async => icon;

  @override
  Future<void> change(AppIcon next) async {
    if (refuses) throw PlatformException(code: 'refused');
    icon = next;
  }
}

Future<void> _pumpSettings(WidgetTester tester, AppIconService service) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appIconServiceProvider.overrideWithValue(service),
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
}

Matcher _isSelected(bool selected) => isSemantics(isButton: true, isSelected: selected);

void main() {
  testWidgets('picking an icon changes it and moves the selection', (tester) async {
    final icons = _FakeIcons(AppIcon.zoom);
    await _pumpSettings(tester, icons);
    expect(tester.getSemantics(find.bySemanticsLabel('Zoom')), _isSelected(true));

    await tester.tap(find.bySemanticsLabel('Pop'));
    await tester.pumpAndSettle();

    expect(icons.icon, AppIcon.pop);
    expect(tester.getSemantics(find.bySemanticsLabel('Pop')), _isSelected(true));
    expect(tester.getSemantics(find.bySemanticsLabel('Zoom')), _isSelected(false));
  });

  testWidgets('a refused change says so and keeps the old selection', (tester) async {
    await _pumpSettings(tester, _FakeIcons(AppIcon.zoom, refuses: true));

    await tester.tap(find.bySemanticsLabel('Board'));
    await tester.pumpAndSettle();

    expect(find.text('The icon could not be changed. Try again.'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Zoom')), _isSelected(true));
  });

  testWidgets('the picker is hidden when the device cannot change icons', (tester) async {
    await _pumpSettings(tester, _FakeIcons(null));
    expect(find.text('APP ICON'), findsNothing);
    await tester.scrollUntilVisible(find.text('ABOUT'), 100);
    expect(find.text('APP ICON'), findsNothing);
  });

  testWidgets('only Android warns that the app restarts', (tester) async {
    await _pumpSettings(tester, _FakeIcons(AppIcon.zoom));
    final android = Theme.of(tester.element(find.byType(SettingsScreen))).platform == TargetPlatform.android;
    expect(find.text('The app restarts when you change its icon.'), android ? findsOneWidget : findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));

  group('platform channel', () {
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    const service = PlatformAppIconService();
    tearDown(() => messenger.setMockMessageHandler(PlatformAppIconService.channel.name, null));

    test('without native support, no icon is reported', () async {
      messenger.setMockMessageHandler(PlatformAppIconService.channel.name, (_) async => null);
      expect(await service.current(), isNull);
    });

    test('icons cross by name', () async {
      var native = 'pop';
      messenger.setMockMethodCallHandler(PlatformAppIconService.channel, (call) async {
        if (call.method == 'change') native = call.arguments as String;
        return call.method == 'current' ? native : null;
      });
      expect(await service.current(), AppIcon.pop);
      await service.change(AppIcon.board);
      expect(await service.current(), AppIcon.board);
    });
  });

  group('native projects know every icon:', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final launcherIcons = File('android/app/src/main/kotlin/com/zg0ul/suuuperXO/suuuperxo/LauncherIcons.kt')
        .readAsStringSync();
    final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();

    for (final icon in AppIcon.values) {
      test(icon.name, () {
        final isDefault = icon == AppIcon.values.first;
        final title = icon.name[0].toUpperCase() + icon.name.substring(1);
        final iosSet = isDefault ? 'AppIcon' : 'AppIcon$title';
        final androidName = isDefault ? 'ic_launcher' : 'ic_launcher_${icon.name}';

        expect(File(icon.asset).existsSync(), isTrue);
        expect(File('ios/Runner/Assets.xcassets/$iosSet.appiconset/icon.png').existsSync(), isTrue);
        expect(File('android/app/src/main/res/mipmap-anydpi-v26/$androidName.xml').existsSync(), isTrue);

        final alias = RegExp('<activity-alias[^>]*".Icon$title"[^>]*>').stringMatch(manifest);
        expect(alias, contains('android:icon="@mipmap/$androidName"'));
        expect(alias, contains('android:enabled="$isDefault"'));
        expect(launcherIcons, contains('"${icon.name}" to "Icon$title"'));

        if (isDefault) return;
        expect(delegate, contains('"${icon.name}": "$iosSet"'));
        final configurations = 'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;'.allMatches(project).length;
        final alternates = RegExp('ALTERNATE_APPICON_NAMES = "[^"]*\\b$iosSet\\b').allMatches(project).length;
        expect(alternates, configurations);
      });
    }
  });
}
