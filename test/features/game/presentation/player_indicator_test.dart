import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/presentation/widgets/player_indicator.dart';
import 'package:suuuperxo/l10n/l10n.dart';

void main() {
  // The match header: both players with the turn count between them, as GameScreen and RoomMatchView lay it out.
  testWidgets('the match header fits a 320 px phone with large text and a two-digit turn count', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    PlayerIndicator side(Player p, {bool trailing = false}) => PlayerIndicator(
      name: p == Player.playerOne ? 'You' : 'Bot',
      characterId: CosmeticIds.characterExo,
      characterState: CharacterState.idle,
      side: p,
      active: !trailing,
      status: trailing ? 'Thinking…' : 'Your turn!',
      trailing: trailing,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3), disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(child: side(Player.playerOne)),
                  const Text('Turn 120'),
                  Expanded(child: side(Player.playerTwo, trailing: true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
