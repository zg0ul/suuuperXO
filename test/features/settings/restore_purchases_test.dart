import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/settings/application/app_icon_controller.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';
import 'package:suuuperxo/features/settings/presentation/screens/settings_screen.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../../support/recording_analytics.dart';
import '../store/fake_store.dart';

class _NoIcons implements AppIconService {
  @override
  Future<AppIcon?> current() async => null;

  @override
  Future<void> change(AppIcon next) async {}
}

Future<void> _pump(WidgetTester tester, {FakeStore? store, RecordingAnalytics? analytics}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appIconServiceProvider.overrideWithValue(_NoIcons()),
        if (store != null) storeRepositoryProvider.overrideWithValue(store),
        if (analytics != null) appAnalyticsProvider.overrideWithValue(analytics),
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

Future<void> _tapRestore(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Restore purchases'));
  await tester.tap(find.text('Restore purchases'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a build with no store has no Restore row', (tester) async {
    await _pump(tester);
    expect(find.text('Restore purchases'), findsNothing);
    expect(find.text('PURCHASES'), findsNothing);
    expect(find.text('Support ID'), findsNothing);
  });

  testWidgets('with nothing bought, Restore says there is nothing to restore', (tester) async {
    final analytics = RecordingAnalytics();
    await _pump(tester, store: FakeStore(), analytics: analytics);
    await _tapRestore(tester);
    expect(find.text('No purchases to restore.'), findsOneWidget);
    expect(analytics.events, ['restore_completed false']);
  });

  testWidgets('with purchases, Restore gives them back', (tester) async {
    final store = FakeStore()
      ..nextRestore = RestoreOutcome.restored
      ..restorable = {StoreIds.noAds};
    final analytics = RecordingAnalytics();
    await _pump(tester, store: store, analytics: analytics);
    await _tapRestore(tester);
    expect(find.text('Your purchases are back.'), findsOneWidget);
    expect(store.owned, {StoreIds.noAds});
    expect(analytics.events, ['restore_completed true']);
  });

  testWidgets('tapping the Support ID copies all of it', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final store = FakeStore();
    await _pump(tester, store: store);
    await tester.ensureVisible(find.text('Support ID'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Support ID'));
    await tester.pumpAndSettle();
    expect(copied, store.id);
    expect(find.text('Support ID copied'), findsOneWidget);
  });

  testWidgets('the Support ID is copied, never shown on screen', (tester) async {
    await _pump(tester, store: FakeStore());
    await tester.ensureVisible(find.text('Support ID'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RCAnonymousID'), findsNothing);
  });

  testWidgets('without an id there is no Support ID row', (tester) async {
    await _pump(tester, store: FakeStore()..id = null);
    expect(find.text('Restore purchases'), findsOneWidget);
    expect(find.text('Support ID'), findsNothing);
  });

  testWidgets('a failed Restore asks the player to check their connection', (tester) async {
    await _pump(tester, store: FakeStore()..nextRestore = RestoreOutcome.failed);
    await _tapRestore(tester);
    expect(find.textContaining('Check your connection'), findsOneWidget);
  });
}
