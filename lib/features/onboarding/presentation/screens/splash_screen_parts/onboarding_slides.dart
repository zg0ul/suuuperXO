part of '../splash_screen.dart';

class _OnboardingSlides extends StatelessWidget {
  final int slideIdx;
  final Color xColor;
  final Color oColor;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onDone;

  const _OnboardingSlides({
    required this.slideIdx,
    required this.xColor,
    required this.oColor,
    required this.onNext,
    required this.onSkip,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final slides = [
      _SlideData(
        title: context.l10n.tutorialForcedBoardTitle,
        body: context.l10n.tutorialForcedBoardBody,
        visual: _ForceDiagram(xColor: xColor, oColor: oColor),
      ),
      _SlideData(
        title: context.l10n.tutorialMetaBoardTitle,
        body: context.l10n.tutorialMetaBoardBody,
        visual: _MetaDiagram(xColor: xColor, oColor: oColor),
      ),
      _SlideData(title: context.l10n.tutorialPracticeTitle, body: null, visual: null, isCta: true),
    ];

    final slide = slides[slideIdx];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.05),
          SafeArea(
            child: Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    onPressed: onSkip,
                    child: Text(
                      context.l10n.skip,
                      style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.bodySmall, color: AppTheme.textSecondary),
                    ),
                  ),
                ),

                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (slide.visual != null) ...[
                          slide.visual!.animate(key: ValueKey(slideIdx)).fadeIn(duration: 500.ms).slideY(begin: 0.2),
                          const SizedBox(height: AppSpacing.s32),
                        ],
                        Column(
                              children: [
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.spaceGrotesk(
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppTypography.headlineSmall,
                                    color: AppTheme.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                if (slide.body != null) ...[
                                  const SizedBox(height: AppSpacing.s12),
                                  Text(
                                    slide.body!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.spaceGrotesk(
                                      fontSize: AppTypography.body,
                                      color: AppTheme.textSecondary,
                                      height: 1.6,
                                    ),
                                  ),
                                ],
                              ],
                            )
                            .animate(key: ValueKey('text_$slideIdx'))
                            .fadeIn(delay: 100.ms, duration: 500.ms)
                            .slideY(begin: 0.1),
                        if (slide.isCta) ...[
                          const SizedBox(height: AppSpacing.s32),
                          AppBtn(
                            label: context.l10n.startPlaying,
                            onTap: onDone,
                          ).animate(key: ValueKey('cta_$slideIdx')).fadeIn(delay: 200.ms, duration: 500.ms),
                        ],
                      ],
                    ),
                  ),
                ),

                // Dots + Next (non-CTA slides)
                if (!slide.isCta)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s28, AppSpacing.none, AppSpacing.s28, AppSpacing.s40),
                    child: Row(
                      children: [
                        // Dots
                        Row(
                          children: List.generate(3, (i) {
                            final active = i == slideIdx;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.only(right: AppSpacing.s6),
                              width: active ? 20 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: active ? xColor : Colors.white.withValues(alpha: 0.2),
                              ),
                            );
                          }),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: onNext,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24, vertical: AppSpacing.s12),
                            decoration: BoxDecoration(color: xColor, borderRadius: BorderRadius.circular(10)),
                            child: Text(
                              context.l10n.tutorialNext,
                              style: GoogleFonts.spaceGrotesk(
                                fontWeight: FontWeight.w600,
                                fontSize: AppTypography.body,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
