import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/screens/game_screen.dart';
import 'package:suuuperxo/features/game/presentation/widgets/reset_rush_rules_card.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

final _l10n = AppLocalizationsEn();

Future<ProviderContainer> _open(WidgetTester tester, GameParams params, {Map<String, Object> stored = const {}}) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(container.dispose);
  container.read(gameControllerProvider.notifier).startGame(variant: params.variant, timeControl: params.timeControl);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: GameScreen(params: params),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  return container;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('the first Reset Rush game opens with its rules, once', (tester) async {
    final container = await _open(tester, const GameParams(variant: GameVariant.resetRush));
    expect(find.byType(ResetRushRulesCard), findsOneWidget);
    expect(find.text(_l10n.resetRushRuleWin(5)), findsOneWidget);

    await tester.tap(find.text(_l10n.rulesGotIt));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ResetRushRulesCard), findsNothing);
    expect(container.read(resetRushRulesSeenProvider), isTrue);
    expect(container.read(sharedPreferencesProvider).getBool(resetRushRulesSeenKey), isTrue);
  });

  testWidgets('after that, the rules open from the menu', (tester) async {
    await _open(tester, const GameParams(variant: GameVariant.resetRush), stored: {resetRushRulesSeenKey: true});
    expect(find.byType(ResetRushRulesCard), findsNothing);

    await tester.tap(find.text(_l10n.menu));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(_l10n.rulesButton));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ResetRushRulesCard), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('Classic shows no rules and no Rules button', (tester) async {
    await _open(tester, const GameParams());
    expect(find.byType(ResetRushRulesCard), findsNothing);
    await tester.tap(find.text(_l10n.menu));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(_l10n.rulesButton), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('a Speed clock waits while the first rules are open', (tester) async {
    await _open(tester, const GameParams(variant: GameVariant.resetRush, timeControl: TimeControl.speed));
    await tester.pump(const Duration(seconds: 20));
    expect(find.byType(ResetRushRulesCard), findsOneWidget, reason: 'no timeout behind the rules');
    await tester.tap(find.text(_l10n.rulesGotIt));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('15'), findsOneWidget);
  });
}
