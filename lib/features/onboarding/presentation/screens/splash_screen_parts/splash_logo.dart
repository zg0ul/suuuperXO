part of '../splash_screen.dart';

class _SplashLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.07),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LogoWidget(size: LogoSize.lg)
                    .animate()
                    .fadeIn(duration: 600.ms)
                    .scale(begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  context.l10n.ultimateStrategy,
                  style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.bodySmall, color: AppTheme.textSecondary),
                ).animate().fadeIn(delay: 300.ms, duration: 600.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
