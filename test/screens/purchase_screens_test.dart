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
import 'package:suuuperxo/features/locker/presentation/screens/locker_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/features/store/presentation/widgets/pack_offer_sheet.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

import '../features/store/fake_store.dart';
import '../fixtures/seeded_history.dart';

/// The Locker's store cards in each state, at phone size.
/// SCREENS=1 flutter test test/screens/purchase_screens_test.dart   → build/screens/store_*.png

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

Future<void> _pump(
  WidgetTester tester,
  FakeStore store, {
  Widget? screen,
  Size size = const Size(390, 1500),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = size * 2;
  tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
  tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({MatchHistoryStore.key: seededHistory(13)});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs), storeRepositoryProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  await container.read(storeEntitlementsProvider.notifier).sync();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Material(
          color: AppTheme.canvas,
          child: RepaintBoundary(
            key: const ValueKey('shot'),
            child: ColoredBox(
              color: AppTheme.canvas,
              child: Column(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (context) => MediaQuery.removePadding(
                        context: context,
                        removeBottom: true,
                        child: screen ?? const LockerScreen(),
                      ),
                    ),
                  ),
                  if (screen == null) MediaQuery.withNoTextScaling(child: const BottomNavWidget(active: NavTab.locker)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _capture(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('build/screens/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes.buffer.asUint8List());
  });
}

final _states = <String, FakeStore Function()>{
  'unowned': FakeStore.new,
  'ads_removed': () => FakeStore(owned: {StoreIds.noAds}),
  'all_owned': () => FakeStore(owned: {StoreIds.noAds, StoreIds.supporterPack}),
  'unavailable': () => FakeStore()..offerList = null,
};

void main() {
  setUpAll(_loadBundledFonts);

  for (final MapEntry(key: name, value: make) in _states.entries) {
    testWidgets('store cards ($name) fit at 320x568 and 1.3x text', (tester) async {
      await _pump(tester, make(), size: const Size(320, 568), scale: 1.3);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Restore purchases'), 300, scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }

  group('screenshots', () {
    for (final MapEntry(key: name, value: make) in _states.entries) {
      testWidgets('capture store $name', (tester) async {
        await _pump(tester, make());
        await tester.scrollUntilVisible(find.text('Restore purchases'), 300, scrollable: find.byType(Scrollable).first);
        await tester.pump(const Duration(milliseconds: 400));
        await _capture(tester, 'store_$name');
      });
    }
    testWidgets('capture store pack sheet', (tester) async {
      await _pump(
        tester,
        FakeStore(),
        screen: const Align(alignment: Alignment.bottomCenter, child: PackOfferSheet()),
        size: const Size(390, 700),
      );
      await _capture(tester, 'store_pack_sheet');
    });
  }, skip: Platform.environment['SCREENS'] != '1' ? 'set SCREENS=1 to write build/screens/*.png' : false);
}
