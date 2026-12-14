import 'package:suuuperxo/core/feedback/sound_effects.dart';

class RecordingSoundPlayer implements SoundPlayer {
  final played = <SoundEffect>[];

  @override
  void play(SoundEffect effect) => played.add(effect);
}
