import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/rooms/application/online_data_deletion.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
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

Future<List<String>> _pumpSettings(WidgetTester tester, Future<OnlineDataDeletion> Function() delete) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final calls = <String>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appIconServiceProvider.overrideWithValue(_NoIcons()),
        deleteOnlineDataProvider.overrideWithValue(() {
          calls.add('delete');
          return delete();
        }),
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
  return calls;
}

Future<void> _ask(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Delete online data'));
  await tester.tap(find.text('Delete online data'));
  await tester.pumpAndSettle();
  expect(find.text('Delete your online data?'), findsOneWidget);
}

void main() {
  testWidgets('screen readers announce the delete row as a button', (tester) async {
    await _pumpSettings(tester, () async => OnlineDataDeletion.deleted);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Delete online data')),
      isSemantics(isButton: true, hasTapAction: true),
    );
  });

  testWidgets('deleting online data asks first, and cancelling deletes nothing', (tester) async {
    final calls = await _pumpSettings(tester, () async => OnlineDataDeletion.deleted);
    await _ask(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.text('Delete your online data?'), findsNothing);
  });

  testWidgets('confirming deletes the online data and says so', (tester) async {
    final calls = await _pumpSettings(tester, () async => OnlineDataDeletion.deleted);
    await _ask(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(calls, ['delete']);
    expect(find.text('Your online data is deleted.'), findsOneWidget);
  });

  testWidgets('a phone that never played online is told there is nothing to delete', (tester) async {
    await _pumpSettings(tester, () async => OnlineDataDeletion.nothingStored);
    await _ask(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('This phone has no online data to delete.'), findsOneWidget);
  });

  testWidgets('a failed deletion says so, so the player can try again', (tester) async {
    await _pumpSettings(tester, () async => throw const RoomFailure('unavailable'));
    await _ask(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Your online data could not be deleted. Check your connection and try again.'), findsOneWidget);
  });
}
