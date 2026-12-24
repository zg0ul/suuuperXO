import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/progression_engine.dart';
import 'package:suuuperxo/features/progression/presentation/achievement_copy.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

part 'achievements_screen_parts/achievement_tile.dart';

/// Every achievement: unlocked ones with their tick, counted ones with progress, the rest locked with what they ask.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final progress = ref.watch(progressionProvider);
    final unlocked = achievementCatalog.where((a) => progress.achievements.containsKey(a.id)).length;
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: l10n.achievements,
              subtitle: l10n.achievementsSubtitle(unlocked, achievementCatalog.length),
              trailing: const CoinPill(),
              onBack: () => leaveScreen(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s8),
              child: Row(
                children: [
                  const LevelBadge(),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      l10n.levelLabel(progress.level.level),
                      style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s20 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount: achievementCatalog.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s8),
                itemBuilder: (context, i) {
                  final a = achievementCatalog[i];
                  return _AchievementTile(
                    achievement: a,
                    unlocked: progress.achievements.containsKey(a.id),
                    progress: ProgressionEngine.progressOf(progress, a),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
