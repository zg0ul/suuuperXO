import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The app's sounds. Files are in `assets/sounds/`, CC0: Kenney's (see LICENSE-kenney.txt there) and our own
/// placeholder `reset.wav` (see README.md there).
enum SoundEffect {
  /// A mark lands on the board.
  place(players: 3),

  /// A small board is won.
  capture(players: 2),

  /// Reset Rush: a capture wipes the open boards. Our own placeholder sweep (CC0), not from Kenney.
  reset,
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

  /// Frees the native players, for example when the player turns sound off. The next [play] loads them again.
  void release();
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  void play(SoundEffect effect) {}

  @override
  void release() {}
}

/// One native player with one sound loaded.
abstract interface class SoundChannel {
  /// Plays the sound from the top, cutting off this channel's previous play if it is still going.
  Future<void> replay();

  Future<void> dispose();
}

/// Plays through `audioplayers`, mixed with whatever the phone is already playing. A fixed set of
/// [SoundEffect.players] native players per sound, made on first use and taken in turn, so a long Speed game reuses
/// the same few players instead of making one per sound.
class AudioplayersSoundPlayer implements SoundPlayer {
  AudioplayersSoundPlayer({@visibleForTesting Future<SoundChannel> Function(SoundEffect effect)? load})
    : _load = load ?? _AudioplayersChannel.load;

  final Future<SoundChannel> Function(SoundEffect effect) _load;
  final _banks = <SoundEffect, _Bank>{};
  bool _broken = false;

  /// The audio session the players use. iOS: `ambient`, which is quiet on silent and already mixes with other audio;
  /// iOS refuses an explicit `mixWithOthers` with it, and that refusal used to turn every sound off. Android: game
  /// audio on the media volume, with no audio focus so the player's music keeps playing. (`respectSilence` would put
  /// the effects on the ringtone stream instead: ringer volume, and the speaker even with headphones in.)
  @visibleForTesting
  static AudioContext buildAudioContext() => AudioContext(
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  @override
  void play(SoundEffect effect) {
    if (_broken) return;
    final bank = _banks[effect] ??= _Bank(effect, _load);
    unawaited(_play(effect, bank));
  }

  Future<void> _play(SoundEffect effect, _Bank bank) async {
    try {
      final channel = await bank.next();
      // Sound was turned off while the players loaded.
      if (!identical(_banks[effect], bank)) return;
      await channel.replay();
    } on Object catch (e) {
      // A player freed by release() mid-play is not a fault.
      if (!identical(_banks[effect], bank)) return;
      // No audio plugin or no audio device: stay quiet for the rest of the session.
      _broken = true;
      release();
      debugPrint('Sound "${effect.name}" failed, sounds off: $e');
    }
  }

  @override
  void release() {
    final banks = [..._banks.values];
    _banks.clear();
    for (final bank in banks) {
      unawaited(bank.dispose());
    }
  }
}

/// The channels of one sound, taken in turn.
class _Bank {
  _Bank(SoundEffect effect, Future<SoundChannel> Function(SoundEffect effect) load)
    : _channels = _loadAll(effect, load);

  final Future<List<SoundChannel>> _channels;
  int _turn = 0;

  Future<SoundChannel> next() async {
    final channels = await _channels;
    return channels[_turn++ % channels.length];
  }

  Future<void> dispose() async {
    try {
      await Future.wait([for (final channel in await _channels) channel.dispose()]);
    } on Object catch (e) {
      // Nothing more can be freed; the players are dropped either way.
      debugPrint('Freeing sounds failed: $e');
    }
  }

  static Future<List<SoundChannel>> _loadAll(
    SoundEffect effect,
    Future<SoundChannel> Function(SoundEffect) load,
  ) async {
    final channels = <SoundChannel>[];
    try {
      for (var i = 0; i < effect.players; i++) {
        channels.add(await load(effect));
      }
      return channels;
    } on Object {
      for (final channel in channels) {
        channel.dispose().ignore();
      }
      rethrow;
    }
  }
}

/// One `audioplayers` player kept for the whole session and restarted on each play.
///
/// Not `AudioPool`: in Android's low-latency mode a pool only takes a player back when the caller stops it, because
/// SoundPool never reports the end of a sound, so every play made a new native player that was never freed. Here
/// the set is fixed, and stop-then-resume starts a new SoundPool stream on the same player.
class _AudioplayersChannel implements SoundChannel {
  _AudioplayersChannel(this._player);

  final AudioPlayer _player;

  static final _context = AudioplayersSoundPlayer.buildAudioContext();

  static Future<SoundChannel> load(SoundEffect effect) async {
    // No position updates: nothing reads them, and a low-latency player never finishes, so they would poll forever.
    final player = AudioPlayer()..positionUpdater = null;
    try {
      // SoundPool on Android: the shortest delay between the tap and the click.
      await player.setPlayerMode(
        defaultTargetPlatform == TargetPlatform.android ? PlayerMode.lowLatency : PlayerMode.mediaPlayer,
      );
      await player.setAudioContext(_context);
      // Back to the start, ready to resume, when a sound ends.
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(effect.asset));
      return _AudioplayersChannel(player);
    } on Object {
      player.dispose().ignore();
      rethrow;
    }
  }

  @override
  Future<void> replay() async {
    // A finished sound is already stopped at the start (iOS). A low-latency player never reports the end, so it
    // still counts as playing and is stopped first.
    if (_player.state == PlayerState.playing) await _player.stop();
    await _player.resume();
  }

  @override
  Future<void> dispose() => _player.dispose();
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
