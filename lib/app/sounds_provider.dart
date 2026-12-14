import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';

/// Silent unless overridden: `main.dart` installs [AudioplayersSoundPlayer], so tests never reach the audio plugin.
final soundPlayerProvider = Provider<SoundPlayer>((ref) => const SilentSoundPlayer());

/// Sound effects, off when the player turned them off in Settings. Turning them off frees the native players;
/// `main.dart` keeps this provider listened to, so that happens at once rather than at the next sound.
final soundsProvider = Provider<Sounds>((ref) {
  final player = ref.watch(soundPlayerProvider);
  final enabled = ref.watch(appSettingsProvider.select((s) => s.sfx));
  if (!enabled) player.release();
  return Sounds(player, enabled: enabled);
});
