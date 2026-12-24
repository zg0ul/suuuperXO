part of '../mode_screen.dart';

/// A mode. Only the picked one is filled, ticked and shows its rules; the rest stay short, so the list can grow.
class _VariantCard extends StatelessWidget {
  final GameVariant variant;
  final bool selected;
  final VoidCallback onTap;

  const _VariantCard({required this.variant, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = _look(l10n, variant);
    final name = variantName(l10n, variant);
    final tagline = variantTagline(l10n, variant);
    final ink = selected ? AppTheme.ink : Colors.white;

    return StickerCard(
      color: selected ? look.accent : AppTheme.card,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      padding: const EdgeInsets.all(AppSpacing.s14),
      selected: selected,
      onTap: onTap,
      semanticLabel: [name, look.personality, tagline, ...look.rules].join('. '),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: AppSpacing.s80 + AppSpacing.s8,
            child: DecoratedBox(
              decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(AppSpacing.s16)),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s6),
                child: VariantPreview(variant: variant),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: AppTypography.style(AppTypography.headlineSmall, weight: FontWeight.w700, color: ink),
                      ),
                    ),
                    _SelectionMark(selected: selected, accent: look.accent),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  tagline,
                  style: AppTypography.style(
                    AppTypography.body,
                    weight: FontWeight.w700,
                    color: selected ? ink : AppTheme.muted,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: AppSpacing.s6),
                if (selected)
                  for (final rule in look.rules)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s6),
                            child: Icon(Icons.circle, size: AppSpacing.s6, color: ink),
                          ),
                          const SizedBox(width: AppSpacing.s6),
                          Expanded(
                            child: Text(
                              rule,
                              style: AppTypography.style(
                                AppTypography.label,
                                weight: FontWeight.w500,
                                color: ink,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                else
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s4,
                    children: [
                      _Pill(label: look.personality, fill: look.accent),
                      if (look.isNew) _Pill(label: l10n.modeNew, fill: AppTheme.yellow),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
