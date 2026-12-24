import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/presentation/widgets/variant_preview.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// The Reset Rush rules in four short lines, with the looping preview of a wipe above them. Shown over the board
/// on a player's first Reset Rush game and from the match menu.
class ResetRushRulesCard extends StatelessWidget {
  const ResetRushRulesCard({super.key, required this.onDone, this.rules = ResetRushRules.standard});

  final VoidCallback onDone;

  /// Wider than this and the lines get too long to read at a glance.
  static const maxWidth = 420.0;

  /// Where the win count comes from, so the copy follows a tuning change.
  final ResetRushRules rules;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lines = [
      l10n.resetRushRuleWipe,
      l10n.resetRushRuleKeep,
      l10n.resetRushRuleAnywhere,
      if (rules.majority case final count?) l10n.resetRushRuleWin(count),
    ];
    return StickerCard(
      color: AppTheme.card,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.resetRushRulesTitle,
              textAlign: TextAlign.center,
              style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
          // Shrinks first on a short screen, so the rules and the button always fit.
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: AppSpacing.s80 * 1.75),
              child: const Center(child: VariantPreview(variant: GameVariant.resetRush)),
            ),
          ),
          for (final (index, line) in lines.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s10,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: AppSpacing.s24,
                    height: AppSpacing.s24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.yellow,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.ink, width: AppSticker.border - 1),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: AppTypography.style(AppTypography.label, weight: FontWeight.w700, color: AppTheme.ink),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    line,
                    style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.muted),
                  ),
                ),
              ],
            ),
          StickerButton(label: l10n.rulesGotIt, onPressed: onDone, size: StickerSize.medium),
        ],
      ),
    );
  }
}
