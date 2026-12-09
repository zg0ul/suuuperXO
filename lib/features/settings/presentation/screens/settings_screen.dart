import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_toggle.dart';

part 'settings_screen_parts/info_row.dart';
part 'settings_screen_parts/section.dart';
part 'settings_screen_parts/toggle_row.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s20),
          children: [
            Text(
              l10n.settings,
              style: AppTypography.style(AppTypography.headlineLarge, weight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.s12),
            _Section(
              title: l10n.gameplay,
              children: [
                // ponytail: sound/music/hint toggles return when audio and hints exist.
                _ToggleRow(label: l10n.haptics, value: settings.haptics, onChanged: (_) => notifier.toggleHaptics()),
                _ToggleRow(
                  label: l10n.roundedBoardStyle,
                  value: settings.roundedBoards,
                  onChanged: (_) => notifier.toggleRounded(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            _Section(
              title: l10n.about,
              children: [_InfoRow(label: l10n.version, value: l10n.prototypeVersion)],
            ),
          ],
        ),
      ),
    );
  }
}
