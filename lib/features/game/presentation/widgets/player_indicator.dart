import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/side_mark.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// One side of the match header: mascot, mark and name, and a status line. The waiting side's mascot shrinks: its
/// colour says who it is, so it must never fade. Text takes the equipped theme's screen colours.
class PlayerIndicator extends ConsumerWidget {
  final String name;
  final String characterId;
  final CharacterState characterState;
  final Player side;
  final bool active;
  final String status;

  /// Mirrors the layout for the right-hand side of the header.
  final bool trailing;

  const PlayerIndicator({
    super.key,
    required this.name,
    required this.characterId,
    required this.characterState,
    required this.side,
    required this.active,
    required this.status,
    this.trailing = false,
  });

  /// Below this width the mascot shrinks.
  static const _roomyWidth = 128.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = ref.watch(equippedBoardThemeProvider);
    final label = Flexible(
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: theme.screenText),
      ),
    );
    Widget texts(bool narrow) {
      final mark = SideMark(side, size: narrow ? AppSpacing.s16 : AppSpacing.s24);
      return Column(
        crossAxisAlignment: trailing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: narrow ? AppSpacing.s4 : AppSpacing.s6,
            children: trailing ? [label, mark] : [mark, label],
          ),
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.style(
              AppTypography.label,
              weight: FontWeight.w600,
              color: active ? theme.screenHighlight : theme.screenMuted,
            ),
          ),
        ],
      );
    }

    Widget mascot(double size) => AnimatedScale(
      scale: active ? 1 : 0.78,
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      child: CharacterView(characterId: characterId, state: characterState, size: size, side: side, showBadge: false),
    );
    final sideLabel = side == Player.playerOne ? l10n.sideX : l10n.sideO;

    return Semantics(
      container: true,
      label: l10n.playerIndicatorLabel(name, sideLabel, status),
      excludeSemantics: true,
      // A narrow header (small phone, large text, a long turn count) gets a smaller mascot so the name still fits.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < _roomyWidth;
          final face = mascot(narrow ? AppSpacing.s32 : AppSpacing.s48);
          return Row(
            spacing: narrow ? AppSpacing.s4 : AppSpacing.s8,
            children: trailing ? [Expanded(child: texts(narrow)), face] : [face, Expanded(child: texts(narrow))],
          );
        },
      ),
    );
  }
}
