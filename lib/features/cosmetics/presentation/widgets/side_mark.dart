import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

/// The mark a player is using, beside their name, in the colour it has on the board.
class SideMark extends ConsumerWidget {
  const SideMark(this.side, {super.key, this.size = AppSpacing.s24});

  final Player side;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accents = ref.watch(accentColorsProvider);
    return SymbolView(player: side, size: size, color: side == Player.playerOne ? accents.x : accents.o);
  }
}
