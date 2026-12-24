import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// A number of coins, drawn the same way wherever coins show: the coin, then the number in the surrounding text style.
class CoinAmount extends StatelessWidget {
  const CoinAmount({super.key, required this.amount, this.iconSize = AppSpacing.s20, this.iconColor = AppTheme.yellow});

  final int amount;
  final double iconSize;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s6,
      children: [
        Icon(Icons.monetization_on_rounded, color: iconColor, size: iconSize),
        Text(context.l10n.countValue(amount), maxLines: 1),
      ],
    );
  }
}
