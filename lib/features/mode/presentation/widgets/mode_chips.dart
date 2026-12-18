import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/play_selection.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

/// Compact mode picker for Home: one chip per variant, then a Speed chip that switches the 15 s clock on and off.
class ModeChips extends ConsumerWidget {
  const ModeChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pick = ref.watch(playSelectionProvider);
    final selection = ref.read(playSelectionProvider.notifier);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        for (final variant in GameVariant.values)
          TabChip(
            label: variantName(l10n, variant),
            selected: pick.variant == variant,
            onTap: () => selection.pickVariant(variant),
          ),
        TabChip(
          label: l10n.speed,
          selected: pick.timeControl.isTimed,
          onTap: () =>
              selection.pickTimeControl(pick.timeControl.isTimed ? const TimeControl.untimed() : TimeControl.speed),
        ),
      ],
    );
  }
}
