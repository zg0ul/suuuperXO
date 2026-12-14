part of '../coached_game_screen.dart';

/// The coach's tip above the board: what just happened, and why. Fixed height, so the board never jumps; a long
/// tip at large text sizes shrinks to fit instead.
class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.title, required this.body});

  final String? title;
  final String? body;

  static const _height = AppSpacing.s80 + AppSpacing.s16;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final body = this.body;
    return SizedBox(
      height: _height,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: title == null || body == null
            ? const SizedBox.expand()
            : Semantics(
                key: ValueKey((title, body)),
                liveRegion: true,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppSticker.radiusSm),
                    border: Border.all(color: AppTheme.ink, width: AppSticker.border),
                    boxShadow: const [BoxShadow(color: AppTheme.ink, offset: Offset(0, AppSticker.shadowSm))],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpacing.s4,
                          children: [
                            Text(
                              title,
                              style: AppTypography.style(
                                AppTypography.titleSmall,
                                weight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                            Text(
                              body,
                              style: AppTypography.style(
                                AppTypography.body,
                                weight: FontWeight.w500,
                                color: AppTheme.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
