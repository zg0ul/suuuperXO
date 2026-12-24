import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';

part 'victory_celebration_parts/confetti_painter.dart';
part 'victory_celebration_parts/fireworks.dart';
part 'victory_celebration_parts/fireworks_painter.dart';

/// The backdrop of a winning result screen, filling the space it is given: [celebrationId] picks Confetti (still dots)
/// or Fireworks (bursts that repeat; one frozen frame when the system asks for reduced motion). Unknown ids get
/// Confetti. It takes no input and sits behind the content.
class VictoryCelebration extends StatelessWidget {
  const VictoryCelebration({super.key, required this.celebrationId});

  final String? celebrationId;

  @override
  Widget build(BuildContext context) => switch (celebrationId) {
    CosmeticIds.victoryFireworks => const _Fireworks(),
    _ => const CustomPaint(painter: _ConfettiPainter(), size: Size.infinite),
  };
}
