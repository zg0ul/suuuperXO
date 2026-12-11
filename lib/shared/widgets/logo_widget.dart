import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/l10n/l10n.dart';

enum LogoSize { sm, md, lg }

class LogoWidget extends ConsumerWidget {
  final LogoSize size;

  const LogoWidget({super.key, this.size = LogoSize.md});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(equippedBoardThemeProvider);

    final (:title, :mark) = switch (size) {
      LogoSize.sm => AppTypography.wordmarkSmall,
      LogoSize.md => AppTypography.wordmarkMedium,
      LogoSize.lg => AppTypography.wordmarkLarge,
    };

    final baseStyle = AppTypography.style(title, weight: FontWeight.w700, letterSpacing: -0.02 * title);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(context.l10n.logoWordmark, style: baseStyle.copyWith(color: AppTheme.textPrimary)),
        Text(
          'X',
          style: baseStyle.copyWith(fontSize: mark, color: theme.accentYou),
        ),
        Text(
          'O',
          style: baseStyle.copyWith(fontSize: mark, color: theme.accentThem),
        ),
      ],
    );
  }
}
