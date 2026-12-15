import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';

part 'placement_effect_parts/burst_painters.dart';

/// How a mark lands: wraps the freshly placed [child] in the animation of [placementId], once. [size] is the cell the
/// mark sits in; bursts spread over about that much. Unknown ids get Pop, and reduced motion shows [child] as it is.
class PlacementEffect extends StatelessWidget {
  const PlacementEffect({
    super.key,
    required this.placementId,
    required this.size,
    required this.color,
    required this.child,
  });

  final String? placementId;
  final double size;

  /// The colour of the mark, which a splash is made of.
  final Color color;
  final Widget child;

  static const _burst = Duration(milliseconds: 700);

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final fx = child.animate();
    return switch (placementId) {
      CosmeticIds.placeStamp =>
        fx
            .scale(begin: const Offset(1.4, 1.4), duration: 140.ms, curve: Curves.easeIn)
            .rotate(begin: -0.03, end: 0, duration: 140.ms, curve: Curves.easeOut),
      // The mark drops in, flattens on landing, and the splash goes off at that moment.
      CosmeticIds.placeSplash => _withBurst(
        fx
            .scale(begin: const Offset(1.3, 1.3), duration: 130.ms, curve: Curves.easeIn)
            .then()
            .scale(begin: const Offset(1.14, 0.86), duration: 260.ms, curve: Curves.elasticOut),
        _SplashPainter.new,
        delay: 120.ms,
      ),
      CosmeticIds.placeSparkle => _withBurst(
        fx.scale(begin: const Offset(0.4, 0.4), duration: 220.ms, curve: Curves.easeOutBack),
        _SparklePainter.new,
        delay: 60.ms,
      ),
      _ => fx.scale(begin: const Offset(0.4, 0.4), duration: 220.ms, curve: Curves.easeOutBack),
    };
  }

  Widget _withBurst(Widget mark, CustomPainter Function(double t, Color color) painter, {required Duration delay}) {
    return Stack(
      alignment: Alignment.center,
      // The burst reaches past the cell on purpose.
      clipBehavior: Clip.none,
      children: [
        IgnorePointer(
          child: SizedBox.square(
            dimension: size,
            child: const SizedBox.shrink()
                .animate(delay: delay)
                .custom(
                  duration: _burst,
                  builder: (_, t, _) => CustomPaint(painter: painter(t, color)),
                ),
          ),
        ),
        mark,
      ],
    );
  }
}
