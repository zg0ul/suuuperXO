import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// The coin balance as a small sticker pill. Tappable when [onTap] is set (Home opens the Locker).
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
      height: onTap == null ? null : AppSpacing.s48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s6),
      onTap: onTap,
      semanticLabel: onTap == null ? null : label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on_rounded, color: AppTheme.yellow, size: AppSpacing.s20),
          const SizedBox(width: AppSpacing.s6),
          Text(
            context.l10n.countValue(coins),
            style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
    return onTap == null ? Semantics(label: label, excludeSemantics: true, child: pill) : pill;
  }
}
