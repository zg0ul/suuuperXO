import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_surface.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

Future<void> _pumpOn(WidgetTester tester, String themeId, {Widget child = const SizedBox.expand()}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        equippedBoardThemeProvider.overrideWithValue(boardThemeById(themeId)),
      ],
      child: MaterialApp(
        home: MatchSurface(child: Center(child: child)),
      ),
    ),
  );
}

Future<SystemUiOverlayStyle> _statusBarOn(WidgetTester tester, String themeId) async {
  await _pumpOn(tester, themeId);
  return tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(find.byType(AnnotatedRegion<SystemUiOverlayStyle>).last)
      .value;
}

void main() {
  testWidgets('a light theme turns the status bar dark, so the clock stays readable', (tester) async {
    final style = await _statusBarOn(tester, 'board.arctic_white');
    expect(style.statusBarIconBrightness, Brightness.dark);
    expect(style.statusBarBrightness, Brightness.light);
  });

  testWidgets('a dark theme keeps the light status bar', (tester) async {
    final style = await _statusBarOn(tester, 'board.default_dark');
    expect(style.statusBarIconBrightness, Brightness.light);
    expect(style.statusBarBrightness, Brightness.dark);
  });

  group('a disabled button', () {
    const button = StickerButton(label: 'Undo', onPressed: null, expand: false);
    StickerCard card(WidgetTester tester) => tester.widget<StickerCard>(find.byType(StickerCard));

    testWidgets('is a pale pill on a light theme, not the dark navy one', (tester) async {
      await _pumpOn(tester, 'board.arctic_white', child: button);
      expect(card(tester).color.computeLuminance(), greaterThan(0.4));
      expect(tester.widget<Text>(find.text('Undo')).style?.color?.computeLuminance(), lessThan(0.25));
    });

    testWidgets('keeps the usual colours on a dark theme', (tester) async {
      await _pumpOn(tester, 'board.default_dark', child: button);
      expect(card(tester).color, AppTheme.disabledFill);
    });
  });
}
