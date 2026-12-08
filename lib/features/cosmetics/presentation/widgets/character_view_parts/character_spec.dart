part of '../character_view.dart';

enum _Glyph { x, o }

/// Per-character data. Adding a mascot = one entry in [_specs] (plus a painter
/// branch if it needs a new body shape or glyph).
class _CharacterSpec {
  const _CharacterSpec({
    required this.name,
    required this.color,
    required this.cornerRadius,
    required this.glyph,
    required this.tilt,
    required this.mouthScale,
  });

  final String Function(AppLocalizations l10n) name;
  final Color color;

  /// Fraction of the body side; 0.5 is a circle.
  final double cornerRadius;
  final _Glyph glyph;

  /// Idle tilt in radians.
  final double tilt;
  final double mouthScale;
}

const _fallbackId = CosmeticIds.characterExo;

final _specs = <String, _CharacterSpec>{
  _fallbackId: _CharacterSpec(
    name: (l10n) => l10n.characterExo,
    color: const Color(0xFF00D4AA),
    cornerRadius: 0.28,
    glyph: _Glyph.x,
    tilt: -8 * math.pi / 180,
    mouthScale: 1,
  ),
  CosmeticIds.characterOla: _CharacterSpec(
    name: (l10n) => l10n.characterOla,
    color: const Color(0xFFFF6B9D),
    cornerRadius: 0.5,
    glyph: _Glyph.o,
    tilt: 6 * math.pi / 180,
    mouthScale: 0.8,
  ),
};

_CharacterSpec _specFor(String id) => _specs[id] ?? _specs[_fallbackId]!;
