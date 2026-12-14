import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';

/// Silent unless overridden: `main.dart` installs [AudioplayersSoundPlayer], so tests never reach the audio plugin.
final soundPlayerProvider = Provider<SoundPlayer>((ref) => const SilentSoundPlayer());

/// Sound effects, off when the player turned them off in Settings.
final soundsProvider = Provider<Sounds>(
  (ref) => Sounds(ref.watch(soundPlayerProvider), enabled: ref.watch(appSettingsProvider.select((s) => s.sfx))),
);
