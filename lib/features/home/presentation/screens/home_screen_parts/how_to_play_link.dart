part of '../home_screen.dart';

/// A quiet link under the title to the rules and the practice game, where a new player looks first.
class _HowToPlayLink extends StatelessWidget {
  const _HowToPlayLink();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.s20),
        onTap: () => unawaited(context.push<void>(HowToPlayRoute.path)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.help_outline_rounded, color: AppTheme.muted, size: AppSpacing.s20),
              const SizedBox(width: AppSpacing.s6),
              Text(
                context.l10n.howToPlay,
                style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
