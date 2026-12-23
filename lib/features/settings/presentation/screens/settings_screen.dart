import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_language.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/rooms/application/online_data_deletion.dart';
import 'package:suuuperxo/features/settings/application/app_icon_controller.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';
import 'package:suuuperxo/features/store/application/purchase_controller.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/presentation/restore_feedback.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_toggle.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'settings_screen_parts/ad_privacy_row.dart';
part 'settings_screen_parts/app_icon_picker.dart';
part 'settings_screen_parts/app_icon_tile.dart';
part 'settings_screen_parts/delete_data_row.dart';
part 'settings_screen_parts/delete_data_sheet.dart';
part 'settings_screen_parts/info_row.dart';
part 'settings_screen_parts/language_picker.dart';
part 'settings_screen_parts/link_row.dart';
part 'settings_screen_parts/restore_purchases_row.dart';
part 'settings_screen_parts/section.dart';
part 'settings_screen_parts/support_id_row.dart';
part 'settings_screen_parts/toggle_row.dart';

/// Opened from the gear on the Me tab.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(appSettingsProvider);
    final appIcon = ref.watch(appIconProvider).value;
    final adChoices = ref.watch(adPrivacyOptionsRequiredProvider).value ?? false;
    final supportId = ref.watch(supportIdProvider).value;
    final notifier = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(title: l10n.settings, onBack: () => leaveScreen(context)),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s20 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  _Section(
                    title: l10n.gameplay,
                    children: [
                      _LinkRow(label: l10n.howToPlay, onTap: () => unawaited(context.push<void>(HowToPlayRoute.path))),
                      // ponytail: music and hint toggles return when music and hints exist.
                      _ToggleRow(label: l10n.soundEffects, value: settings.sfx, onChanged: (_) => notifier.toggleSfx()),
                      _ToggleRow(
                        label: l10n.haptics,
                        value: settings.haptics,
                        onChanged: (_) => notifier.toggleHaptics(),
                      ),
                      _ToggleRow(
                        label: l10n.roundedBoardStyle,
                        value: settings.roundedBoards,
                        onChanged: (_) => notifier.toggleRounded(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  _Section(title: l10n.language, children: const [_LanguagePicker()]),
                  if (appIcon != null) ...[
                    const SizedBox(height: AppSpacing.s8),
                    _Section(
                      title: l10n.appIcon,
                      children: [_AppIconPicker(selected: appIcon)],
                    ),
                  ],
                  if (ref.watch(storeAvailableProvider)) ...[
                    const SizedBox(height: AppSpacing.s8),
                    _Section(
                      title: l10n.storePurchases,
                      children: [
                        const _RestorePurchasesRow(),
                        if (supportId != null) _SupportIdRow(id: supportId),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s8),
                  _Section(
                    title: l10n.privacy,
                    children: [if (adChoices) const _AdPrivacyRow(), const _DeleteDataRow()],
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  _Section(
                    title: l10n.about,
                    children: [_InfoRow(label: l10n.version, value: l10n.prototypeVersion)],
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
