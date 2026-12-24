import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/puzzle_route.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/tab_header.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_today.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_progress.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'puzzles_screen_parts/calendar_header.dart';
part 'puzzles_screen_parts/day_cell.dart';
part 'puzzles_screen_parts/legend_item.dart';
part 'puzzles_screen_parts/puzzle_calendar.dart';
part 'puzzles_screen_parts/today_card.dart';

/// The Puzzles tab: today's puzzle, then a calendar showing how each day went. Any past day can be opened.
class PuzzlesScreen extends StatelessWidget {
  const PuzzlesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            TabHeader(title: context.l10n.puzzles),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s20 + MediaQuery.paddingOf(context).bottom,
                ),
                children: const [
                  _TodayCard(),
                  SizedBox(height: AppSpacing.s16),
                  _PuzzleCalendar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
