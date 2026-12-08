import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';

Future<ProviderContainer> containerWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  const d = AppSettings();

  test('defaults on a fresh install', () async {
    final s = (await containerWith({})).read(appSettingsProvider);
    expect(
      (s.sfx, s.music, s.haptics, s.showHints, s.roundedBoards),
      (d.sfx, d.music, d.haptics, d.showHints, d.roundedBoards),
    );
  });

  test('every setting survives a restart (new container over the same prefs)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer make() {
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      return c;
    }

    make().read(appSettingsProvider.notifier)
      ..toggleHints()
      ..toggleRounded()
      ..toggleSfx()
      ..toggleMusic()
      ..toggleHaptics();

    final s = make().read(appSettingsProvider);
    expect(s.showHints, !d.showHints);
    expect(s.roundedBoards, !d.roundedBoards);
    expect(s.sfx, !d.sfx);
    expect(s.music, !d.music);
    expect(s.haptics, !d.haptics);
  });

  test('corrupt or unknown stored values fall back to defaults', () async {
    final s = (await containerWith({'settings.sfx': 'yes', 'settings.haptics': 7, 'settings.music': true}))
        .read(appSettingsProvider);
    expect(s.sfx, d.sfx);
    expect(s.haptics, d.haptics);
    expect(s.music, true); // valid keys still load
  });

  test('onboarding flag defaults false, persists once completed, ignores junk', () async {
    expect((await containerWith({})).read(onboardingDoneProvider), false);
    expect((await containerWith({onboardingDoneKey: 'x'})).read(onboardingDoneProvider), false);
    final c = await containerWith({});
    c.read(onboardingDoneProvider.notifier).complete();
    expect(c.read(sharedPreferencesProvider).getBool(onboardingDoneKey), true);
    expect((await containerWith({onboardingDoneKey: true})).read(onboardingDoneProvider), true);
  });
}
