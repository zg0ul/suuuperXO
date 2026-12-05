import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';

import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'bottom_nav_widget_parts/nav_item.dart';

enum NavTab { home, play, stats, shop }

class BottomNavWidget extends ConsumerWidget {
  final NavTab active;

  const BottomNavWidget({super.key, required this.active});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final xColor = ref.watch(appSettingsProvider).xColor;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Row(
        children: [
          _NavItem(
            label: context.l10n.home,
            active: active == NavTab.home,
            color: xColor,
            icon: _homeIcon,
            onTap: () => context.go('/home'),
          ),
          _NavItem(
            label: context.l10n.play,
            active: active == NavTab.play,
            color: xColor,
            icon: _playIcon,
            onTap: () => context.go('/modes'),
          ),
          _NavItem(
            label: context.l10n.stats,
            active: active == NavTab.stats,
            color: xColor,
            icon: _statsIcon,
            onTap: () => context.go('/stats'),
          ),
          _NavItem(
            label: context.l10n.shop,
            active: active == NavTab.shop,
            color: xColor,
            icon: _shopIcon,
            onTap: () => context.go('/shop'),
          ),
        ],
      ),
    );
  }

  Widget Function(Color) get _homeIcon =>
      (c) => Icon(Icons.home_rounded, color: c, size: 22);
  Widget Function(Color) get _playIcon =>
      (c) => Icon(Icons.grid_view_rounded, color: c, size: 22);
  Widget Function(Color) get _statsIcon =>
      (c) => Icon(Icons.show_chart_rounded, color: c, size: 22);
  Widget Function(Color) get _shopIcon =>
      (c) => Icon(Icons.shopping_bag_outlined, color: c, size: 22);
}
