import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';

const _exo = CosmeticIds.characterExo;
const _ola = CosmeticIds.characterOla;
const _bloo = CosmeticIds.characterBloo;

final _themes = cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>();
final _characters = cosmeticsIn(CosmeticCategory.character).cast<CharacterDefinition>();
final _default = boardThemeById('board.default_dark');
final _forest = boardThemeById('board.forest');

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

typedef _Rgb = (double, double, double);

double _toLinear(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

/// Machado et al. 2009, full severity, applied to linear RGB.
const _visions = <String, List<_Rgb>>{
  'normal': [(1, 0, 0), (0, 1, 0), (0, 0, 1)],
  'protanopia': [(0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)],
  'deuteranopia': [(0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)],
  'tritanopia': [(1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)],
};

/// [color] in OKLab as someone with [vision] sees it.
_Rgb _seen(Color color, List<_Rgb> vision) {
  final (r0, g0, b0) = (_toLinear(color.r), _toLinear(color.g), _toLinear(color.b));
  double dot(_Rgb row, double x, double y, double z) => row.$1 * x + row.$2 * y + row.$3 * z;
  final [r, g, b] = [for (final row in vision) dot(row, r0, g0, b0).clamp(0.0, 1.0)];
  double root(_Rgb row) => math.pow(dot(row, r, g, b), 1 / 3).toDouble();
  final l = root((0.4122214708, 0.5363325363, 0.0514459929));
  final m = root((0.2119034982, 0.6806995451, 0.1073969566));
  final s = root((0.0883024619, 0.2817188376, 0.6299787005));
  return (
    dot((0.2104542553, 0.7936177850, -0.0040720468), l, m, s),
    dot((1.9779984951, -2.4285922050, 0.4505937099), l, m, s),
    dot((0.0259040371, 0.7827717662, -0.8086757660), l, m, s),
  );
}

/// Perceptual distance on a 0-100 scale.
double _distance(Color a, Color b, List<_Rgb> vision) {
  final (p, q) = (_seen(a, vision), _seen(b, vision));
  return 100 * math.sqrt(math.pow(p.$1 - q.$1, 2) + math.pow(p.$2 - q.$2, 2) + math.pow(p.$3 - q.$3, 2));
}

void main() {
  group('who wears what', () {
    test('on the default board every mascot wears its own colour, on the board and around it', () {
      final colors = matchColors(_default, mine: _bloo, theirs: _exo);
      expect(colors.marks, (x: characterById(_bloo)!.color, o: characterById(_exo)!.color));
      expect(colors.accents, colors.marks);
    });

    test('any other theme dresses both players, whichever mascots they picked', () {
      for (final mine in _characters) {
        for (final theirs in _characters) {
          final colors = matchColors(_forest, mine: mine.id, theirs: theirs.id);
          expect(colors.marks, (x: _forest.you, o: _forest.them));
        }
      }
    });

    test('swapping X and O moves the shape, never a player\'s colour', () {
      for (final theme in _themes) {
        final asX = matchColors(theme, mine: _exo, theirs: _ola);
        final asO = matchColors(theme, mine: _exo, theirs: _ola, mySide: Player.playerTwo);
        expect(asO.marks, (x: asX.marks.o, o: asX.marks.x), reason: theme.id);
        expect(asO.accents, (x: asX.accents.o, o: asX.accents.x), reason: theme.id);
      }
    });

    test('when both picked the same mascot, mine keeps its colour and the friend\'s changes', () {
      for (final c in _characters.where((c) => c.keepsColorOnBoard)) {
        expect(matchColors(_default, mine: c.id, theirs: c.id).marks, (x: c.color, o: c.rivalColor));
      }
    });

    // The default board can only keep colours for the mascots the colour-blind pairing test below covers. A newer
    // mascot, or one this build does not know, hands both players the board's own two colours.
    test('a mascot that does not keep its colour dresses both players in the board\'s', () {
      final newer = _characters.where((c) => !c.keepsColorOnBoard);
      expect(newer.map((c) => c.id), containsAll([CosmeticIds.characterZig, CosmeticIds.characterPuff]));
      for (final c in newer) {
        for (final other in [_exo, _ola, _bloo, c.id]) {
          for (final (mine, theirs) in [(c.id, other), (other, c.id)]) {
            final colors = matchColors(_default, mine: mine, theirs: theirs);
            expect(colors.marks, (x: _default.you, o: _default.them), reason: '$mine vs $theirs');
            expect(colors.accents, colors.marks, reason: '$mine vs $theirs');
          }
        }
      }
      expect(matchColors(_default, mine: _bloo, theirs: 'character.from_the_future').marks, (
        x: _default.you,
        o: _default.them,
      ));
    });
  });

  // A mark reaches 3:1 on every layer it can sit on, for every theme and every two mascots that can meet. A legal
  // board is tinted in the mover's colour, so marks are checked on both players' tints.
  test('both players stay readable on every layer of every board and on the screens around it', () {
    for (final t in _themes) {
      for (final mine in _characters) {
        for (final theirs in _characters) {
          final pair = '${t.id}: ${mine.id} vs ${theirs.id}';
          final (:marks, :accents) = matchColors(t, mine: mine.id, theirs: theirs.id);
          final tints = {
            for (final mover in [marks.x, marks.o]) 'tint of $mover': activeTileFill(t.preview, mover, t.legalTint),
          };
          for (final mark in [marks.x, marks.o]) {
            final layers = {
              'board': t.preview,
              ...tints,
              'last on board': Color.alphaBlend(mark.withValues(alpha: 0.15), t.preview),
              for (final MapEntry(:key, :value) in tints.entries)
                'last on $key': Color.alphaBlend(mark.withValues(alpha: 0.15), value),
              'won fill': wonTileFill(t.preview, mark),
            };
            layers.forEach((name, layer) {
              expect(_contrast(mark, layer), greaterThanOrEqualTo(3), reason: '$pair, $mark on $name');
            });
          }
          for (final accent in [accents.x, accents.o]) {
            for (final surface in [AppTheme.bg, AppTheme.canvas, AppTheme.card, AppTheme.cardRaised]) {
              expect(_contrast(accent, surface), greaterThanOrEqualTo(3), reason: '$pair, $accent on $surface');
            }
          }
          // Around the board, mascots wear the accents, or the marks on a light screen (MatchSurface).
          for (final worn in t.screenIsLight ? [marks.x, marks.o] : [accents.x, accents.o]) {
            expect(_contrast(worn, t.screen), greaterThanOrEqualTo(3), reason: '$pair, $worn on the match screen');
          }
        }
      }
    }
  });

  // Colour says who a mark belongs to. The old teal and pink were 4 apart for red-green colour blindness; a glance
  // needs about 10, so 12 leaves some room.
  test('the two players never look alike, for any colour vision', () {
    for (final t in _themes) {
      for (final mine in _characters) {
        for (final theirs in _characters) {
          final (:marks, :accents) = matchColors(t, mine: mine.id, theirs: theirs.id);
          _visions.forEach((name, vision) {
            final reason = '${t.id}: ${mine.id} vs ${theirs.id}, $name';
            expect(_distance(marks.x, marks.o, vision), greaterThanOrEqualTo(12), reason: reason);
            expect(_distance(accents.x, accents.o, vision), greaterThanOrEqualTo(12), reason: '$reason, around it');
          });
        }
      }
    }
  });
}
