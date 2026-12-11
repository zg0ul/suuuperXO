import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

/// Dresses everything below for one pairing: which mascots meet, and which letter this phone's player has.
class MatchColorsScope extends ConsumerWidget {
  const MatchColorsScope({
    super.key,
    required this.mine,
    required this.theirs,
    required this.mySide,
    required this.child,
  });

  final String mine;
  final String theirs;
  final Player mySide;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = matchColors(ref.watch(equippedBoardThemeProvider), mine: mine, theirs: theirs, mySide: mySide);
    return ProviderScope(
      overrides: [
        markColorsProvider.overrideWithValue(colors.marks),
        accentColorsProvider.overrideWithValue(colors.accents),
      ],
      child: child,
    );
  }
}
