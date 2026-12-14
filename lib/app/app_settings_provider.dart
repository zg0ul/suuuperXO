import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final bool showHints;
  final bool roundedBoards; // soft style
  final bool sfx;
  final bool music;
  final bool haptics;

  const AppSettings({
    this.showHints = false,
    this.roundedBoards = true,
    this.sfx = true,
    this.music = false,
    this.haptics = true,
  });

  AppSettings copyWith({bool? showHints, bool? roundedBoards, bool? sfx, bool? music, bool? haptics}) {
    return AppSettings(
      showHints: showHints ?? this.showHints,
      roundedBoards: roundedBoards ?? this.roundedBoards,
      sfx: sfx ?? this.sfx,
      music: music ?? this.music,
      haptics: haptics ?? this.haptics,
    );
  }
}

/// Overridden in main() (and in tests) with the already-loaded instance so reads are synchronous.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

class AppSettingsNotifier extends Notifier<AppSettings> {
  static const _hintsKey = 'settings.showHints';
  static const _roundedKey = 'settings.roundedBoards';
  static const _sfxKey = 'settings.sfx';
  static const _musicKey = 'settings.music';
  static const _hapticsKey = 'settings.haptics';

  late final SharedPreferences _prefs = ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    const d = AppSettings();
    // A wrong-typed or unknown stored value falls back to the default instead of throwing.
    T read<T>(String key, T fallback, T? Function(Object? raw) parse) {
      try {
        return parse(_prefs.get(key)) ?? fallback;
      } catch (_) {
        return fallback;
      }
    }

    bool? asBool(Object? v) => v is bool ? v : null;

    return AppSettings(
      showHints: read(_hintsKey, d.showHints, asBool),
      roundedBoards: read(_roundedKey, d.roundedBoards, asBool),
      sfx: read(_sfxKey, d.sfx, asBool),
      music: read(_musicKey, d.music, asBool),
      haptics: read(_hapticsKey, d.haptics, asBool),
    );
  }

  // Write-through: every change updates state and storage together (fire-and-forget; prefs caches in memory).
  void _set(AppSettings next) {
    state = next;
    unawaited(_prefs.setBool(_hintsKey, next.showHints));
    unawaited(_prefs.setBool(_roundedKey, next.roundedBoards));
    unawaited(_prefs.setBool(_sfxKey, next.sfx));
    unawaited(_prefs.setBool(_musicKey, next.music));
    unawaited(_prefs.setBool(_hapticsKey, next.haptics));
  }

  void toggleHints() => _set(state.copyWith(showHints: !state.showHints));
  void toggleRounded() => _set(state.copyWith(roundedBoards: !state.roundedBoards));
  void toggleSfx() => _set(state.copyWith(sfx: !state.sfx));
  void toggleMusic() => _set(state.copyWith(music: !state.music));
  void toggleHaptics() => _set(state.copyWith(haptics: !state.haptics));
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

const onboardingDoneKey = 'onboarding.done';

/// True once the player has finished or skipped the onboarding slides.
final onboardingDoneProvider = NotifierProvider<OnboardingDoneNotifier, bool>(OnboardingDoneNotifier.new);

class OnboardingDoneNotifier extends Notifier<bool> {
  @override
  bool build() {
    final v = ref.read(sharedPreferencesProvider).get(onboardingDoneKey);
    return v is bool && v;
  }

  void complete() {
    state = true;
    unawaited(ref.read(sharedPreferencesProvider).setBool(onboardingDoneKey, true));
  }
}

const resetRushRulesSeenKey = 'intro.resetRushRules';

/// True once the player has seen the Reset Rush rules, which open by themselves on their first Reset Rush game.
final resetRushRulesSeenProvider = NotifierProvider<ResetRushRulesSeenNotifier, bool>(ResetRushRulesSeenNotifier.new);

class ResetRushRulesSeenNotifier extends Notifier<bool> {
  @override
  bool build() {
    final v = ref.read(sharedPreferencesProvider).get(resetRushRulesSeenKey);
    return v is bool && v;
  }

  void markSeen() {
    if (state) return;
    state = true;
    unawaited(ref.read(sharedPreferencesProvider).setBool(resetRushRulesSeenKey, true));
  }
}
