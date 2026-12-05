import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';

class PillWidget extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final bool dimmed;
  final VoidCallback? onTap;

  const PillWidget({
    super.key,
    required this.label,
    required this.active,
    required this.color,
    this.dimmed = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: dimmed ? 0.4 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: active ? color : Colors.white.withValues(alpha: 0.12), width: 1.5),
            color: active ? color.withValues(alpha: 0.13) : Colors.transparent,
          ),
          child: Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w600,
              fontSize: AppTypography.label,
              color: active ? color : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
