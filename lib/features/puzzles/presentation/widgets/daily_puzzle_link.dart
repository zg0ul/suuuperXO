import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_streak.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// A link under the title on Home to today's puzzle. Shows a tick once it is solved, and the streak.
/// Kept small so Home still fits one screen; the goal is read out to screen readers.
class DailyPuzzleLink extends ConsumerWidget {
  const DailyPuzzleLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = calendarDay(ref.read(puzzleClockProvider)());
    final solvedDays = ref.watch(puzzleProgressProvider);
    final solved = solvedDays.contains(today);
    final streak = puzzleStreak(solvedDays, today);
    final status = solved ? l10n.puzzleSolvedTag : l10n.puzzleWinIn(winInFor(today));
    final line = streak > 0 ? '$status · ${l10n.puzzleStreak(streak)}' : status;

    return Semantics(
      button: true,
      label: '${l10n.puzzleTitle}, $line',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.s20),
        onTap: () => unawaited(context.push<void>(PuzzleRoute.path)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s14, vertical: AppSpacing.s8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                solved ? Icons.check_circle_rounded : Icons.extension_rounded,
                color: solved ? AppTheme.success : AppTheme.yellow,
                size: AppSpacing.s20,
              ),
              const SizedBox(width: AppSpacing.s6),
              Text(
                l10n.puzzleTitle,
                style: AppTypography.style(
                  AppTypography.titleSmall,
                  weight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              if (streak > 0) ...[
                const SizedBox(width: AppSpacing.s6),
                const Icon(Icons.local_fire_department_rounded, color: AppTheme.yellow, size: AppSpacing.s18),
                Text(
                  '$streak',
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: AppTheme.yellow),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
