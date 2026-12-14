import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'mode_screen_parts/mode_card.dart';

class ModeScreen extends StatelessWidget {
  const ModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final modes = [
      (
        timeControl: const TimeControl.untimed(),
        label: l10n.classic,
        icon: Icons.grid_view_rounded,
        desc: l10n.classicDescription,
        color: AppTheme.teal,
      ),
      (
        timeControl: TimeControl.speed,
        label: l10n.speed,
        icon: Icons.bolt_rounded,
        desc: l10n.speedDescription,
        color: AppTheme.pink,
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s24, AppSpacing.s20, AppSpacing.s16),
          children: [
            Text(
              l10n.selectMode,
              style: AppTypography.style(AppTypography.headlineLarge, weight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.s20),
            for (final m in modes) ...[
              _ModeCard(
                label: m.label,
                description: m.desc,
                icon: m.icon,
                color: m.color,
                onTap: () => unawaited(context.push<void>('/setup', extra: SetupParams(timeControl: m.timeControl))),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
          ],
        ),
      ),
    );
  }
}
