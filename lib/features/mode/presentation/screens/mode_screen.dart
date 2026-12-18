import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/play_selection.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/features/game/presentation/widgets/variant_preview.dart';
import 'package:suuuperxo/features/mode/presentation/widgets/play_actions.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'mode_screen_parts/pill.dart';
part 'mode_screen_parts/variant_card.dart';
part 'mode_screen_parts/variant_look.dart';

/// The Arcade: every game variant with its personality, rules and a preview, a clock, then who to play.
class ModeScreen extends ConsumerWidget {
  const ModeScreen({super.key});

  static const _clocks = [TimeControl.untimed(), TimeControl.speed];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pick = ref.watch(playSelectionProvider);
    final selection = ref.read(playSelectionProvider.notifier);
    final heading = AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: AppTheme.muted);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s24, AppSpacing.s20, AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.arcadeTitle,
                  style: AppTypography.style(AppTypography.headlineLarge, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                l10n.arcadeSubtitle,
                style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
              ),
              const SizedBox(height: AppSpacing.s20),
              for (final variant in GameVariant.values) ...[
                _VariantCard(
                  variant: variant,
                  selected: pick.variant == variant,
                  onTap: () => selection.pickVariant(variant),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
              const SizedBox(height: AppSpacing.s8),
              Semantics(header: true, child: Text(l10n.arcadeClock, style: heading)),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final clock in _clocks)
                    TabChip(
                      label: timeControlLabel(l10n, clock),
                      selected: pick.timeControl == clock,
                      onTap: () => selection.pickTimeControl(clock),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s24),
              const PlayActions(),
              const SizedBox(height: AppSpacing.s16),
              Text(
                l10n.arcadeMoreSoon,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.label, weight: FontWeight.w500, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
