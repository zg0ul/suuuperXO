import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/level_curve.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The player's level in a sticker disc, ringed by progress toward the next one. Shows [progress] when given (the
/// reward summary animates it), otherwise the player's own.
class LevelBadge extends ConsumerWidget {
  const LevelBadge({super.key, this.progress, this.size = AppSpacing.s48, this.onTap});

  final LevelProgress? progress;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LevelProgress p = progress ?? ref.watch(levelProgressProvider);
    final l10n = context.l10n;
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.cardRaised,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.ink, width: AppSticker.border),
        boxShadow: const [BoxShadow(color: AppTheme.ink, offset: Offset(0, AppSticker.shadowSm))],
      ),
      padding: const EdgeInsets.all(AppSpacing.s3),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: p.fraction,
            strokeWidth: AppSticker.border,
            color: AppTheme.yellow,
            backgroundColor: AppTheme.ink,
            strokeCap: StrokeCap.round,
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Text(
                  '${p.level}',
                  style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final label = l10n.levelBadgeSemantics(p.level, p.xpIntoLevel, p.xpForLevel);
    if (onTap == null) return Semantics(label: label, excludeSemantics: true, child: badge);
    // The tap target reaches 48 dp even when the disc is drawn smaller.
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: AppSpacing.s48, minHeight: AppSpacing.s48),
          child: Center(widthFactor: 1, heightFactor: 1, child: badge),
        ),
      ),
    );
  }
}
