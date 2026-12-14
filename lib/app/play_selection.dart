import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';

/// The mode and clock the player picked, shared by Home and the Arcade so both start the same match.
typedef PlaySelectionState = ({GameVariant variant, TimeControl timeControl});

final playSelectionProvider = NotifierProvider<PlaySelection, PlaySelectionState>(PlaySelection.new);

class PlaySelection extends Notifier<PlaySelectionState> {
  @override
  PlaySelectionState build() => (variant: GameVariant.classic, timeControl: const TimeControl.untimed());

  void pickVariant(GameVariant variant) => state = (variant: variant, timeControl: state.timeControl);

  void pickTimeControl(TimeControl timeControl) => state = (variant: state.variant, timeControl: timeControl);
}
