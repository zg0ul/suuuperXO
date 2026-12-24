import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/game/presentation/widgets/board_pointer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/reward_summary_view.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_today.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'puzzle_screen_parts/day_stepper.dart';
part 'puzzle_screen_parts/puzzle_status.dart';

/// The daily puzzle: find the one move that forces a win in the moves given. It opens on [day], or today's when
/// null; the arrows step back through earlier days. Every puzzle is made on the phone from its date (see `generateDailyPuzzle`).
class PuzzleScreen extends HookConsumerWidget {
  const PuzzleScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(puzzleTodayProvider);
    final day = useState(this.day ?? today);
    final view = ref.watch(puzzleControllerProvider(day.value));
    final controller = ref.read(puzzleControllerProvider(day.value).notifier);
    final theme = ref.watch(equippedBoardThemeProvider);
    final marks = ref.watch(markColorsProvider);
    final puzzle = view.puzzle;
    final game = view.game;
    final number = puzzleNumberOf(day.value);
    final date = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag()).format(day.value);

    void step(int days) {
      ref.read(hapticsProvider).select();
      day.value = DateTime(day.value.year, day.value.month, day.value.day + days);
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: l10n.puzzleTitle,
              subtitle: '${l10n.puzzleNumber(number)} · $date',
              onBack: () => context.pop(),
            ),
            _DayStepper(
              label: puzzle == null ? '' : '${l10n.puzzleWinIn(puzzle.winIn)} · ${l10n.puzzleYouPlayX}',
              onEarlier: day.value.isAfter(firstPuzzleDay) ? () => step(-1) : null,
              onLater: day.value.isBefore(today) ? () => step(1) : null,
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: game == null
                        ? Center(
                            child: view.phase == PuzzlePhase.unavailable
                                ? Text(l10n.puzzleUnavailable, style: _bodyStyle)
                                : const CircularProgressIndicator(color: AppTheme.yellow),
                          )
                        : Stack(
                            children: [
                              Positioned.fill(
                                child: MetaBoardWidget(
                                  game: game,
                                  lastMove: view.lastMove,
                                  onMove: view.phase == PuzzlePhase.yourMove
                                      ? (b, c) => unawaited(controller.move(b, c))
                                      : null,
                                ),
                              ),
                              Positioned.fill(
                                child: BoardPointer(hint: view.hint, color: marks.x, halo: theme.preview),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            _PuzzleStatus(view: view, day: day.value),
            if (view.phase == PuzzlePhase.solved)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.none),
                child: RewardSummaryView(eventId: controller.rewardEventId),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s16),
              child: Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: StickerButton(
                      label: l10n.puzzleTryAgain,
                      onPressed: switch (view.phase) {
                        PuzzlePhase.missed || PuzzlePhase.solved || PuzzlePhase.yourMove when game != null => () {
                          ref.read(hapticsProvider).select();
                          controller.retry();
                        },
                        _ => null,
                      },
                      variant: StickerVariant.secondary,
                      size: StickerSize.medium,
                    ),
                  ),
                  Expanded(
                    child: StickerButton(
                      label: l10n.coachHint,
                      onPressed: view.phase == PuzzlePhase.yourMove && !view.hinting && view.hint == null
                          ? () {
                              ref.read(hapticsProvider).select();
                              unawaited(controller.showHint());
                            }
                          : null,
                      size: StickerSize.medium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _bodyStyle = AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.muted);
