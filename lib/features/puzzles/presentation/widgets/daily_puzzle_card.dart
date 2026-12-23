import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_today.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// Today's puzzle on the Play tab: bright with a Solve button while it waits, quiet once it is done. Waiting, it opens
/// the puzzle; done, it opens the Puzzles tab.
class DailyPuzzleCard extends ConsumerWidget {
  const DailyPuzzleCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final done = ref.watch(todayPuzzleDoneProvider);
    final streak = ref.watch(puzzleStreakProvider);
    final title = done ? l10n.puzzleSolvedCard : l10n.puzzleTitle;
    final subtitle = done ? l10n.puzzleNextTomorrow : l10n.puzzleWinIn(winInFor(ref.watch(puzzleTodayProvider)));
    final ink = done ? Colors.white : AppTheme.ink;
    final streakColor = done ? AppTheme.yellow : AppTheme.ink;

    return StickerCard(
      color: done ? AppTheme.card : AppTheme.teal,
      radius: AppSpacing.s20,
      depth: AppSticker.shadow,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s10),
      semanticLabel: [title, subtitle, if (streak > 0) l10n.puzzleStreak(streak)].join(', '),
      onTap: () => done ? context.go(PuzzleRoute.tab) : unawaited(context.push<void>(PuzzleRoute.path)),
      child: Row(
        children: [
          Container(
            width: AppSpacing.s40,
            height: AppSpacing.s40,
            decoration: BoxDecoration(
              color: done ? AppTheme.teal : AppTheme.ink,
              borderRadius: BorderRadius.circular(AppSpacing.s14),
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.extension_rounded,
              color: done ? AppTheme.ink : AppTheme.teal,
              size: AppSpacing.s24,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            // One line each, shrinking together: a narrow phone with large text would split words.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: ink),
                  ),
                  Text(
                    subtitle,
                    style: AppTypography.style(
                      AppTypography.bodySmall,
                      weight: FontWeight.w600,
                      color: done ? AppTheme.muted : AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (streak > 0) ...[
            const SizedBox(width: AppSpacing.s6),
            Icon(Icons.local_fire_department_rounded, color: streakColor, size: AppSpacing.s24),
            Text(
              l10n.countValue(streak),
              style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: streakColor),
            ),
            const SizedBox(width: AppSpacing.s6),
          ],
          if (!done) ...[
            const SizedBox(width: AppSpacing.s6),
            DecoratedBox(
              decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(AppSpacing.s20)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
                child: Text(
                  l10n.puzzleSolve,
                  style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w700, color: AppTheme.teal),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
