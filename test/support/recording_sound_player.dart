import 'package:suuuperxo/core/feedback/sound_effects.dart';

class RecordingSoundPlayer implements SoundPlayer {
  final played = <SoundEffect>[];
  int releases = 0;

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  void release() => releases++;
}
