import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/tutorial_screen.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

Future<void> _loadBundledFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest) {
    final loader = FontLoader((entry as Map<String, dynamic>)['family'] as String);
    for (final font in entry['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load((font as Map<String, dynamic>)['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _pump(WidgetTester tester, {required Size size, double scale = 1}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(
          key: const ValueKey('shot'),
          child: TutorialScreen(onDone: () {}),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _tap(WidgetTester tester, int board, int cell) async {
  await tester.tap(find.byKey(ValueKey('b${board}c$cell')));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 1200));
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('build/screens/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

/// Plays the whole tutorial, calling [onStep] on each distinct screen.
Future<void> _walk(WidgetTester tester, Future<void> Function(String) onStep) async {
  final l10n = AppLocalizationsEn();
  await onStep('step1');
  await _tap(tester, 4, 5);
  await onStep('step1_won');
  await tester.tap(find.text(l10n.tutorialNext));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 300));
  await onStep('step2');
  await _tap(tester, 0, 1);
  await onStep('step2_thinking');
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(milliseconds: 1200));
  await onStep('step3');
  await _tap(tester, 8, 3);
  await onStep('finish');
  // flutter_animate (cell pop) leaves a zero-duration timer; unmount and let it fire.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(_loadBundledFonts);

  testWidgets('tutorial has no overflow at 320x568 and 1.3x text on every screen', (tester) async {
    await _pump(tester, size: const Size(320, 568), scale: 1.3);
    await _walk(tester, (_) async => expect(tester.takeException(), isNull));
  });

  group('screenshots', () {
    testWidgets('onboarding steps', (tester) async {
      await _pump(tester, size: const Size(390, 844));
      await _walk(tester, (name) => _shot(tester, 'onboarding_$name'));
    });
    testWidgets('onboarding finish at 320x568', (tester) async {
      await _pump(tester, size: const Size(320, 568), scale: 1.3);
      await _walk(
        tester,
        (name) =>
            name == 'step2_thinking' || name == 'finish' ? _shot(tester, 'onboarding_small_$name') : Future.value(),
      );
    });
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
