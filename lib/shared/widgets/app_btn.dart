import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';

enum BtnVariant { primary, secondary, ghost, danger }

class AppBtn extends ConsumerWidget {
  final String label;
  final BtnVariant variant;
  final VoidCallback? onTap;
  final bool disabled;
  final Widget? icon;

  const AppBtn({
    super.key,
    required this.label,
    this.variant = BtnVariant.primary,
    this.onTap,
    this.disabled = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = ref.watch(accentColorsProvider);
    final xColor = marks.x;
    final oColor = marks.o;

    final Color bg;
    final Color fgColor;
    final Border? border;

    switch (variant) {
      case BtnVariant.primary:
        bg = xColor;
        fgColor = Colors.white;
        border = null;
        break;
      case BtnVariant.secondary:
        bg = Colors.transparent;
        fgColor = AppTheme.textPrimary;
        border = Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5);
        break;
      case BtnVariant.ghost:
        bg = Colors.transparent;
        fgColor = AppTheme.textSecondary;
        border = null;
        break;
      case BtnVariant.danger:
        bg = oColor.withValues(alpha: 0.13);
        fgColor = oColor;
        border = Border.all(color: oColor.withValues(alpha: 0.27), width: 1.5);
        break;
    }

    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedOpacity(
        opacity: disabled ? 0.4 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14, horizontal: AppSpacing.s20),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: border),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: AppSpacing.s8)],
              Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.w600,
                  fontSize: AppTypography.bodyLarge,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
