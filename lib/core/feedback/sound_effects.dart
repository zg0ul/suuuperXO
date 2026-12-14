import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The app's sounds. Files are in `assets/sounds/`, CC0 from Kenney (see LICENSE-kenney.txt there).
enum SoundEffect {
  /// A mark lands on the board.
  place(players: 3),

  /// A small board is won.
  capture(players: 2),
  win,
  lose,
  draw,

  /// One of the last seconds of a Speed turn.
  tick(players: 2);

  const SoundEffect({this.players = 1});

  /// How many copies may overlap, so quick moves never cut each other off.
  final int players;

  String get asset => 'sounds/$name.wav';
}

abstract interface class SoundPlayer {
  /// Fire-and-forget. Never throws and never waits: a sound must not hold up a match.
  void play(SoundEffect effect);
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  void play(SoundEffect effect) {}
}

/// Plays through `audioplayers`, mixed with whatever the phone is already playing and silent when the phone is on
/// silent, as a game's effects should be. One small pool per sound, made on first use.
class AudioplayersSoundPlayer implements SoundPlayer {
  final _pools = <SoundEffect, Future<AudioPool>>{};
  bool _broken = false;

  /// The audio session the pools use. iOS: `ambient`, which is quiet on silent and already mixes with other audio;
  /// iOS refuses an explicit `mixWithOthers` with it, and that refusal used to turn every sound off. Android: no audio
  /// focus, so the player's music keeps playing.
  @visibleForTesting
  static AudioContext buildAudioContext() => AudioContext(
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
    android: AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers, respectSilence: true).buildAndroid(),
  );

  static final _context = buildAudioContext();

  @override
  void play(SoundEffect effect) {
    if (_broken) return;
    unawaited(_play(effect));
  }

  Future<void> _play(SoundEffect effect) async {
    try {
      final pool = await (_pools[effect] ??= AudioPool.create(
        source: AssetSource(effect.asset),
        maxPlayers: effect.players,
        audioContext: _context,
        // SoundPool on Android: the shortest delay between the tap and the click.
        playerMode: defaultTargetPlatform == TargetPlatform.android ? PlayerMode.lowLatency : PlayerMode.mediaPlayer,
      ));
      await pool.start();
    } on Object catch (e) {
      // No audio plugin (tests) or no audio device: stay quiet for the rest of the session.
      _broken = true;
      _pools.clear();
      debugPrint('Sound "${effect.name}" failed, sounds off: $e');
    }
  }
}

/// [SoundPlayer] behind the player's Sound effects setting.
class Sounds {
  const Sounds(this._player, {required this.enabled});

  final SoundPlayer _player;
  final bool enabled;

  void play(SoundEffect effect) {
    if (enabled) _player.play(effect);
  }
}
