part of '../splash_screen.dart';

/// The logo pops in on the app's canvas, then Exo and Ola slide in from either side.
class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  static const _tiltExo = -0.14;
  static const _tiltOla = 0.1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: Stack(
        children: [
          const BackdropBlob(alignment: Alignment(-1.5, -0.55), color: AppTheme.teal),
          const BackdropBlob(alignment: Alignment(1.6, 0.35), color: AppTheme.pink),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: LogoWidget(size: LogoSize.lg),
                  ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.8, duration: 600.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    context.l10n.ultimateStrategyTag,
                    style: AppTypography.style(
                      AppTypography.label,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                      letterSpacing: AppTypography.wordmarkTracking,
                    ),
                  ).animate().fadeIn(delay: 300.ms, duration: 400.ms),
                  const SizedBox(height: AppSpacing.s40),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Transform.rotate(
                        angle: _tiltExo,
                        child: const CharacterView(characterId: CosmeticIds.characterExo, size: 96),
                      ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.5, curve: Curves.easeOutBack),
                      const SizedBox(width: AppSpacing.s12),
                      Transform.rotate(
                        angle: _tiltOla,
                        child: const CharacterView(characterId: CosmeticIds.characterOla, size: 84),
                      ).animate().fadeIn(delay: 600.ms).slideX(begin: 0.5, curve: Curves.easeOutBack),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
