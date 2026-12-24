import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_language.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/home/presentation/screens/home_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';

Map<String, dynamic> _arb(String locale) =>
    json.decode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> _messages(Map<String, dynamic> arb) => arb.keys.where((k) => !k.startsWith('@')).toSet();

/// Placeholder names in a message, including those inside plural and select cases. A case body such as `1{top}`
/// follows its label, so a brace right after a word character is not a placeholder.
Set<String> _placeholders(String message) =>
    RegExp(r'(?<![\w=])\{(\w+)[,}]').allMatches(message).map((m) => m.group(1)!).toSet();

Future<void> _pumpBoard(WidgetTester tester, Locale phone, {Widget? child}) async {
  tester.platformDispatcher.localesTestValue = [phone];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: child ?? SizedBox.square(dimension: 360, child: MetaBoardWidget(game: GameState.initial())),
        ),
      ),
    ),
  );
}

void main() {
  test('Settings shows the version this build ships as', () {
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    for (final locale in ['en', 'ar']) {
      expect(_arb(locale)['prototypeVersion'], version, reason: 'lib/l10n/app_$locale.arb');
    }
  });

  test('every English message has an Arabic one with the same placeholders', () {
    final en = _arb('en');
    final ar = _arb('ar');
    expect(_messages(ar), _messages(en));
    for (final key in _messages(en)) {
      expect(_placeholders(ar[key] as String), _placeholders(en[key] as String), reason: key);
    }
  });

  testWidgets('a phone in a language the app lacks gets English, not Arabic', (tester) async {
    await _pumpBoard(tester, const Locale('de'));
    expect(Localizations.localeOf(tester.element(find.byType(MetaBoardWidget))), const Locale('en'));
  });

  testWidgets('in Arabic the app reads right to left, but the board keeps its layout', (tester) async {
    await _pumpBoard(tester, const Locale('ar'));
    final board = tester.element(find.byType(MetaBoardWidget));
    expect(Localizations.localeOf(board), const Locale('ar'));
    expect(Directionality.of(board), TextDirection.rtl);
    // "Top left" must stay top left: the coach and the rules name boards and cells by position.
    double x(String key) => tester.getCenter(find.byKey(ValueKey(key))).dx;
    expect(x('b0c0'), lessThan(x('b0c2')), reason: 'cells are not mirrored');
    expect(x('b0c0'), lessThan(x('b2c0')), reason: 'boards are not mirrored');
  });

  testWidgets('in Arabic the logo still reads suuuperXO, not XO first', (tester) async {
    await _pumpBoard(tester, const Locale('ar'), child: const Center(child: LogoWidget()));
    double x(String text) => tester.getCenter(find.text(text)).dx;
    expect(x('Suuuper'), lessThan(x('X')));
    expect(x('X'), lessThan(x('O')));
    // A screen reader hears the name once, not "O, X, Suuuper".
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('SuuuperXO'), findsOneWidget);
    semantics.dispose();
  });

  test('the picker, iOS and Android offer exactly the languages the app has', () {
    final app = AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();
    expect(AppLanguageNotifier.choices.map((l) => l.languageCode).toSet(), app, reason: 'Settings picker');
    final android = File('android/app/src/main/res/xml/locales_config.xml').readAsStringSync();
    expect(RegExp(r'android:name="(\w+)"').allMatches(android).map((m) => m.group(1)).toSet(), app, reason: 'Android');
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final block = RegExp(r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>', dotAll: true).firstMatch(plist)!;
    expect(
      RegExp(r'<string>(\w+)</string>').allMatches(block.group(1)!).map((m) => m.group(1)).toSet(),
      app,
      reason: 'iOS',
    );
  });

  for (final phone in const [Locale('en'), Locale('ar')]) {
    testWidgets('on Home the speech bubble comes from Ola in ${phone.languageCode}, not from Exo', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await _pumpBoard(tester, phone, child: const HomeScreen());
      await tester.pump(const Duration(seconds: 1));
      double centreX(Finder f) => tester.getCenter(f).dx;
      Finder mascot(String id) => find.byWidgetPredicate((w) => w is CharacterView && w.characterId == id);
      final bubble = centreX(find.byType(SpeechBubble).first);
      final ola = centreX(mascot(CosmeticIds.characterOla));
      final exo = centreX(mascot(CosmeticIds.characterExo));
      expect((bubble - ola).abs(), lessThan((bubble - exo).abs()));
    });
  }
}
