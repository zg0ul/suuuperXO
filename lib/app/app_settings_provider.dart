import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';

class AppSettings {
  final Color xColor;
  final Color oColor;
  final bool showHints;
  final bool roundedBoards; // soft style
  final bool sfx;
  final bool music;
  final bool haptics;

  const AppSettings({
    this.xColor = AppTheme.xDefault,
    this.oColor = AppTheme.oDefault,
    this.showHints = false,
    this.roundedBoards = true,
    this.sfx = true,
    this.music = false,
    this.haptics = true,
  });

  AppSettings copyWith({
    Color? xColor,
    Color? oColor,
    bool? showHints,
    bool? roundedBoards,
    bool? sfx,
    bool? music,
    bool? haptics,
  }) {
    return AppSettings(
      xColor: xColor ?? this.xColor,
      oColor: oColor ?? this.oColor,
      showHints: showHints ?? this.showHints,
      roundedBoards: roundedBoards ?? this.roundedBoards,
      sfx: sfx ?? this.sfx,
      music: music ?? this.music,
      haptics: haptics ?? this.haptics,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  void setXColor(Color c) => state = state.copyWith(xColor: c);
  void setOColor(Color c) => state = state.copyWith(oColor: c);
  void toggleHints() => state = state.copyWith(showHints: !state.showHints);
  void toggleRounded() => state = state.copyWith(roundedBoards: !state.roundedBoards);
  void toggleSfx() => state = state.copyWith(sfx: !state.sfx);
  void toggleMusic() => state = state.copyWith(music: !state.music);
  void toggleHaptics() => state = state.copyWith(haptics: !state.haptics);
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);
