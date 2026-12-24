// Writes assets/sounds/reset.wav: a placeholder "whoosh" for the Reset Rush wipe until a designed sound replaces it.
// Usage: dart run tool/make_reset_sound.dart
//
// Made here from noise and a sine, so it is ours and CC0. Deterministic: the same bytes on every run.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _rate = 22050;
const _seconds = 0.5;

void main() {
  final frames = (_rate * _seconds).round();
  final samples = Float64List(frames);
  var seed = 0x5EED;
  double noise() {
    // xorshift32, so the file never changes with the SDK's Random.
    seed ^= (seed << 13) & 0xFFFFFFFF;
    seed ^= seed >> 17;
    seed ^= (seed << 5) & 0xFFFFFFFF;
    return (seed & 0xFFFF) / 0x8000 - 1;
  }

  // Noise through a band-pass that sweeps down: the air of the shockwave.
  var low = 0.0;
  var band = 0.0;
  for (var i = 0; i < frames; i++) {
    final t = i / _rate;
    final progress = t / _seconds;
    final centre = 2600 * math.pow(0.12, progress); // 2.6 kHz down to ~300 Hz
    final f = 2 * math.sin(math.pi * centre / _rate);
    const damping = 0.35;
    final input = noise();
    final high = input - low - damping * band;
    band += f * high;
    low += f * band;
    final attack = math.min(1.0, t / 0.025);
    final decay = math.pow(1 - progress, 2.2);
    samples[i] = band * attack * decay * 0.9;
  }

  // A short low thump under the start: the hit.
  for (var i = 0; i < frames; i++) {
    final t = i / _rate;
    if (t > 0.18) break;
    final pitch = 95 - 45 * (t / 0.18);
    final envelope = math.min(1.0, t / 0.004) * math.exp(-t * 22);
    samples[i] += math.sin(2 * math.pi * pitch * t) * envelope * 0.7;
  }

  final peak = samples.fold<double>(0, (m, s) => math.max(m, s.abs()));
  final pcm = ByteData(frames * 2);
  for (var i = 0; i < frames; i++) {
    final fadeOut = math.min(1.0, (frames - i) / (_rate * 0.01));
    pcm.setInt16(i * 2, (samples[i] / peak * 0.85 * fadeOut * 32767).round(), Endian.little);
  }

  final header = ByteData(44);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      header.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  header.setUint32(4, 36 + pcm.lengthInBytes, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  header.setUint32(40, pcm.lengthInBytes, Endian.little);

  File('assets/sounds/reset.wav').writeAsBytesSync([...header.buffer.asUint8List(), ...pcm.buffer.asUint8List()]);
}
