import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/nav_tab.dart';

export 'package:suuuperxo/shared/nav_tab.dart';

part 'bottom_nav_widget_parts/nav_item.dart';

/// The flat tab bar: Play, Puzzles, Locker, Me. The current tab is a filled yellow sticker.
class BottomNavWidget extends ConsumerWidget {
  final NavTab active;

  /// Puts a dot on Puzzles until today's puzzle is done.
  final bool puzzleWaiting;

  const BottomNavWidget({super.key, required this.active, this.puzzleWaiting = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    Widget item(NavTab tab, String label, IconData icon, {bool dot = false, String? semanticLabel}) => Expanded(
      child: _NavItem(
        label: label,
        semanticLabel: semanticLabel ?? label,
        icon: icon,
        active: active == tab,
        dot: dot,
        onTap: () {
          if (tab == active) return;
          ref.read(hapticsProvider).select();
          context.go(tab.path);
        },
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.s28)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.s12,
          right: AppSpacing.s12,
          // Zero when the screen already wraps the bar in a SafeArea, so it never double-pads.
          bottom: MediaQuery.paddingOf(context).bottom,
        ),
        child: SizedBox(
          height: AppSpacing.s64,
          child: Row(
            children: [
              item(NavTab.play, l10n.play, Icons.play_arrow_rounded),
              item(
                NavTab.puzzles,
                l10n.puzzles,
                Icons.extension_rounded,
                dot: puzzleWaiting,
                semanticLabel: puzzleWaiting ? l10n.puzzlesWaiting : null,
              ),
              item(NavTab.locker, l10n.locker, Icons.checkroom_rounded),
              item(NavTab.me, l10n.me, Icons.person_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
