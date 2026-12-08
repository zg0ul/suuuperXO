import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'character_view_parts/character_face.dart';
part 'character_view_parts/character_painter.dart';
part 'character_view_parts/character_spec.dart';

/// Renders a brand mascot by [characterId] in one of six expression states.
///
/// Painted natively (no assets). A single [Ticker] drives all loops and the
/// face cross-fade; it only runs while [animate] is true, reduced motion is
/// off and the widget is in an active [TickerMode] (so offscreen routes pay
/// nothing).
class CharacterView extends StatefulWidget {
  const CharacterView({
    required this.characterId,
    this.state = CharacterState.idle,
    this.size = 96,
    this.bodyColor,
    this.side,
    this.animate = true,
    this.semanticLabel,
    super.key,
  });

  final String characterId;
  final CharacterState state;
  final double size;

  /// Overrides the mascot's own color (a character is independent of the X/O side).
  final Color? bodyColor;

  /// The side this character is playing; its glyph goes on the badge. Null shows the mascot's brand glyph
  /// (Exo X, Ola O) or no badge for characters without one.
  final Player? side;
  final bool animate;
  final String? semanticLabel;

  @override
  State<CharacterView> createState() => _CharacterViewState();
}

class _CharacterViewState extends State<CharacterView> with SingleTickerProviderStateMixin {
  final _clock = ValueNotifier<Duration>(Duration.zero);
  late final Ticker _ticker = createTicker((elapsed) => _clock.value = elapsed);
  late CharacterState _from = widget.state;
  Duration _changedAt = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(CharacterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _from = oldWidget.state;
      _changedAt = _clock.value;
    }
    _syncTicker();
  }

  bool get _shouldAnimate => widget.animate && !MediaQuery.disableAnimationsOf(context);

  void _syncTicker() {
    if (_shouldAnimate) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop();
      _clock.value = Duration.zero;
      _changedAt = Duration.zero;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = _specFor(widget.characterId);
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? l10n.characterSemantics(spec.name(l10n), _stateLabel(l10n, widget.state)),
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _CharacterPainter(
            spec: spec,
            color: widget.bodyColor ?? spec.color,
            glyph: switch (widget.side) {
              Player.playerOne => _Glyph.x,
              Player.playerTwo => _Glyph.o,
              null => spec.glyph,
            },
            state: widget.state,
            from: _from,
            changedAt: _changedAt,
            animated: _ticker.isActive,
            clock: _clock,
          ),
        ),
      ),
    );
  }
}

/// The mascot's own body colour (before any override), for screens that must not clash with it.
Color characterBodyColor(String characterId) => _specFor(characterId).color;

String _stateLabel(AppLocalizations l10n, CharacterState state) => switch (state) {
  CharacterState.idle => l10n.characterStateIdle,
  CharacterState.thinking => l10n.characterStateThinking,
  CharacterState.surprised => l10n.characterStateSurprised,
  CharacterState.happy => l10n.characterStateHappy,
  CharacterState.victory => l10n.characterStateVictory,
  CharacterState.defeat => l10n.characterStateDefeat,
};
