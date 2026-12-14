import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/features/game/presentation/widgets/speed_timer.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../support/recording_sound_player.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  late SharedPreferences prefs;
  late RecordingSoundPlayer player;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    player = RecordingSoundPlayer();
  });

  test('the audio session is one iOS accepts: ambient, with no explicit options', () {
    // iOS refuses mixWithOthers with the ambient category, which mixes anyway. The refusal turned every sound off.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final context = AudioplayersSoundPlayer.buildAudioContext();
    expect(context.iOS.category, AVAudioSessionCategory.ambient, reason: 'quiet when the phone is on silent');
    expect(context.iOS.options, isEmpty);
    expect(context.android.audioFocus, AndroidAudioFocus.none, reason: "never pauses the player's music");
  });

  Widget app(Widget child) => ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs), soundPlayerProvider.overrideWithValue(player)],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: child),
      ),
    ),
  );

  test('the Sound effects setting silences every sound', () {
    const Sounds(SilentSoundPlayer(), enabled: true).play(SoundEffect.place);
    Sounds(player, enabled: false).play(SoundEffect.place);
    expect(player.played, isEmpty);
    Sounds(player, enabled: true).play(SoundEffect.win);
    expect(player.played, [SoundEffect.win]);
  });

  test('every sound has a file in the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final effect in SoundEffect.values) {
      final bytes = await rootBundle.load('assets/${effect.asset}');
      expect(bytes.lengthInBytes, greaterThan(1000), reason: effect.name);
    }
  });

  test('the app installs the real player; everywhere else is silent', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(soundPlayerProvider), isA<SilentSoundPlayer>());
  });

  testWidgets('the Speed clock ticks in its last five seconds only, once a second', (tester) async {
    for (final t in [8, 6, 5, 5, 4, 1, 0]) {
      await tester.pumpWidget(app(SpeedTimer(timer: t)));
    }
    expect(player.played, [SoundEffect.tick, SoundEffect.tick, SoundEffect.tick]);
  });

  testWidgets('the result plays its jingle once, however often it rebuilds', (tester) async {
    Widget result(String headline) => app(
      MatchResultView(
        celebrate: true,
        jingle: SoundEffect.win,
        headline: headline,
        subline: '',
        left: (characterId: CosmeticIds.characterExo, state: CharacterState.victory, side: Player.playerOne, size: 80),
        right: (characterId: CosmeticIds.characterOla, state: CharacterState.defeat, side: Player.playerTwo, size: 80),
        onPlayAgain: () {},
        onMenu: () {},
      ),
    );
    await tester.pumpWidget(result('You win!'));
    await tester.pumpWidget(result('You win!!'));
    expect(player.played, [SoundEffect.win]);
  });

  testWidgets('with Sound effects off in Settings, nothing plays', (tester) async {
    await prefs.setBool('settings.sfx', false);
    await tester.pumpWidget(app(const SpeedTimer(timer: 6)));
    await tester.pumpWidget(app(const SpeedTimer(timer: 5)));
    expect(player.played, isEmpty);
  });
}
