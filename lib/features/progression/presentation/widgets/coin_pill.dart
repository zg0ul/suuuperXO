import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_amount.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// The coin balance as a small sticker pill, the same size everywhere. Tappable when [onTap] is set.
class CoinPill extends ConsumerWidget {
  const CoinPill({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinBalanceProvider);
    final label = context.l10n.coinBalanceSemantics(coins);
    final pill = StickerCard(
      color: AppTheme.cardRaised,
      radius: AppSticker.radiusLg,
      depth: AppSticker.shadowSm,
      // 48 with its shadow, a full tap target.
      height: AppSpacing.s48 - AppSticker.shadowSm,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s4),
      onTap: onTap,
      semanticLabel: onTap == null ? null : label,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DefaultTextStyle.merge(
          style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
          child: CoinAmount(amount: coins),
        ),
      ),
    );
    return onTap == null ? Semantics(label: label, excludeSemantics: true, child: pill) : pill;
  }
}
