import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Seconds left on the mover's clock. Each of the last [tickFrom] seconds ticks.
class SpeedTimer extends ConsumerStatefulWidget {
  final int timer;

  const SpeedTimer({super.key, required this.timer});

  static const tickFrom = 5;

  @override
  ConsumerState<SpeedTimer> createState() => _SpeedTimerState();
}

class _SpeedTimerState extends ConsumerState<SpeedTimer> {
  @override
  void didUpdateWidget(SpeedTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final t = widget.timer;
    if (t != oldWidget.timer && t > 0 && t <= SpeedTimer.tickFrom) ref.read(soundsProvider).play(SoundEffect.tick);
  }

  @override
  Widget build(BuildContext context) {
    final timer = widget.timer;
    // Last seconds turn the ring pink so the squeeze reads without a second element.
    final color = timer <= SpeedTimer.tickFrom ? AppTheme.pink : AppTheme.yellow;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        color: AppTheme.card,
      ),
      child: Center(
        child: Text(
          context.l10n.countValue(timer),
          style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}
