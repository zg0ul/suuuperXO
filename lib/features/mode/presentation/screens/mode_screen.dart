import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/app/play_selection.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/features/game/presentation/widgets/variant_preview.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'mode_screen_parts/pill.dart';
part 'mode_screen_parts/selection_mark.dart';
part 'mode_screen_parts/timer_option.dart';
part 'mode_screen_parts/variant_card.dart';
part 'mode_screen_parts/variant_look.dart';

/// Every game mode, then the turn timer. A tap picks at once (the Play tab shows the same pick), and Done goes back.
class ModeScreen extends ConsumerWidget {
  const ModeScreen({super.key});

  static const _clocks = [TimeControl.untimed(), TimeControl.speed];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pick = ref.watch(playSelectionProvider);
    final selection = ref.read(playSelectionProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: l10n.modeChoose, onBack: () => leaveScreen(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s16),
                children: [
                  for (final variant in GameVariant.values) ...[
                    _VariantCard(
                      variant: variant,
                      selected: pick.variant == variant,
                      onTap: () => selection.pickVariant(variant),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                  ],
                  const SizedBox(height: AppSpacing.s8),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.turnTimer,
                      style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: AppTheme.muted),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    spacing: AppSpacing.s10,
                    children: [
                      for (final clock in _clocks)
                        Expanded(
                          child: _TimerOption(
                            label: timeControlLabel(l10n, clock),
                            selected: pick.timeControl == clock,
                            onTap: () => selection.pickTimeControl(clock),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s8),
              child: StickerButton(label: l10n.modeDone, onPressed: () => leaveScreen(context)),
            ),
          ],
        ),
      ),
    );
  }
}
