import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/board_theme.dart';

class AppSettings {
  final Color xColor;
  final Color oColor;
  final bool showHints;
  final bool roundedBoards; // soft style
  final bool sfx;
  final bool music;
  final bool haptics;
  final BoardTheme boardTheme;

  const AppSettings({
    this.xColor = AppTheme.xDefault,
    this.oColor = AppTheme.oDefault,
    this.showHints = false,
    this.roundedBoards = true,
    this.sfx = true,
    this.music = false,
    this.haptics = true,
    this.boardTheme = BoardTheme.defaultDark,
  });

  AppSettings copyWith({
    Color? xColor,
    Color? oColor,
    bool? showHints,
    bool? roundedBoards,
    bool? sfx,
    bool? music,
    bool? haptics,
    BoardTheme? boardTheme,
  }) {
    return AppSettings(
      xColor: xColor ?? this.xColor,
      oColor: oColor ?? this.oColor,
      showHints: showHints ?? this.showHints,
      roundedBoards: roundedBoards ?? this.roundedBoards,
      sfx: sfx ?? this.sfx,
      music: music ?? this.music,
      haptics: haptics ?? this.haptics,
      boardTheme: boardTheme ?? this.boardTheme,
    );
  }
}

/// Overridden in main() (and in tests) with the already-loaded instance so reads are synchronous.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

class AppSettingsNotifier extends Notifier<AppSettings> {
  static const _xColorKey = 'settings.xColor';
  static const _oColorKey = 'settings.oColor';
  static const _hintsKey = 'settings.showHints';
  static const _roundedKey = 'settings.roundedBoards';
  static const _sfxKey = 'settings.sfx';
  static const _musicKey = 'settings.music';
  static const _hapticsKey = 'settings.haptics';
  static const _themeKey = 'settings.boardTheme';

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
    Color? asColor(Object? v) => v is int ? Color(v) : null;

    return AppSettings(
      xColor: read(_xColorKey, d.xColor, asColor),
      oColor: read(_oColorKey, d.oColor, asColor),
      showHints: read(_hintsKey, d.showHints, asBool),
      roundedBoards: read(_roundedKey, d.roundedBoards, asBool),
      sfx: read(_sfxKey, d.sfx, asBool),
      music: read(_musicKey, d.music, asBool),
      haptics: read(_hapticsKey, d.haptics, asBool),
      boardTheme: read(_themeKey, d.boardTheme, (v) => BoardTheme.values.where((t) => t.name == v).firstOrNull),
    );
  }

  // Write-through: every change updates state and storage together (fire-and-forget; prefs caches in memory).
  void _set(AppSettings next) {
    state = next;
    unawaited(_prefs.setInt(_xColorKey, next.xColor.toARGB32()));
    unawaited(_prefs.setInt(_oColorKey, next.oColor.toARGB32()));
    unawaited(_prefs.setBool(_hintsKey, next.showHints));
    unawaited(_prefs.setBool(_roundedKey, next.roundedBoards));
    unawaited(_prefs.setBool(_sfxKey, next.sfx));
    unawaited(_prefs.setBool(_musicKey, next.music));
    unawaited(_prefs.setBool(_hapticsKey, next.haptics));
    unawaited(_prefs.setString(_themeKey, next.boardTheme.name));
  }

  void setXColor(Color c) => _set(state.copyWith(xColor: c));
  void setOColor(Color c) => _set(state.copyWith(oColor: c));
  void toggleHints() => _set(state.copyWith(showHints: !state.showHints));
  void toggleRounded() => _set(state.copyWith(roundedBoards: !state.roundedBoards));
  void toggleSfx() => _set(state.copyWith(sfx: !state.sfx));
  void toggleMusic() => _set(state.copyWith(music: !state.music));
  void toggleHaptics() => _set(state.copyWith(haptics: !state.haptics));
  void applyTheme(BoardTheme theme) => _set(state.copyWith(boardTheme: theme, xColor: theme.x, oColor: theme.o));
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
