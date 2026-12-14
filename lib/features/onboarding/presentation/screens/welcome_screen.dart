import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/backdrop_blob.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

/// First launch, after the splash: a new player picks learning the rules or going straight to Home.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onLearn, required this.onPlay});

  /// "Learn how to play": the rules, with a practice game at the end.
  final VoidCallback onLearn;

  /// "I know how to play": straight to Home.
  final VoidCallback onPlay;

  static const _tiltExo = -0.14;
  static const _tiltOla = 0.1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: Stack(
        children: [
          const BackdropBlob(alignment: Alignment(-1.5, -0.55), color: AppTheme.teal),
          const BackdropBlob(alignment: Alignment(1.6, 0.35), color: AppTheme.pink),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s24, AppSpacing.s20, AppSpacing.s20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.s48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: LogoWidget(size: LogoSize.md),
                      ),
                      const SizedBox(height: AppSpacing.s48),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Transform.rotate(
                                angle: _tiltExo,
                                child: const CharacterView(characterId: CosmeticIds.characterExo, size: 112),
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Transform.rotate(
                                angle: _tiltOla,
                                child: const CharacterView(characterId: CosmeticIds.characterOla, size: 96),
                              ),
                            ],
                          ),
                          PositionedDirectional(
                            end: -AppSpacing.s20,
                            top: -AppSpacing.s36,
                            child: SpeechBubble(text: l10n.welcomeBubble),
                          ),
                        ],
                      ).animate().fadeIn(duration: 300.ms).scaleXY(begin: 0.9, curve: Curves.easeOutBack),
                      const SizedBox(height: AppSpacing.s32),
                      Text(
                        l10n.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: AppTypography.style(
                          AppTypography.headlineLarge,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        l10n.welcomeBody,
                        textAlign: TextAlign.center,
                        style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
                      ),
                      const SizedBox(height: AppSpacing.s32),
                      StickerButton(label: l10n.welcomeLearn, onPressed: onLearn),
                      const SizedBox(height: AppSpacing.s12),
                      StickerButton(label: l10n.welcomePlay, onPressed: onPlay, variant: StickerVariant.secondary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
