import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';

/// Undo is there for a mis-tap, not for taking back a plan that went wrong: it stays open this long after the
/// player's own move, then closes until their next move.
const undoWindow = Duration(seconds: 5);

/// The undo window for a screen. [playerMoves] is `GameController.playerMoves`: each new move opens the window.
typedef UndoWindow = ({int? secondsLeft, void Function() close});

/// [UndoWindow.secondsLeft] counts down while Undo is allowed and is null once it is not. Call
/// [UndoWindow.close] after an undo, so one move cannot be followed by stepping back through the game.
UndoWindow useUndoWindow(int playerMoves) {
  // Ticks belong to the move that started them; a new move starts its own count.
  final tick = useState((move: 0, left: 0));
  final closedAt = useState<int?>(null);

  useEffect(() {
    if (playerMoves == 0) return null;
    var left = undoWindow.inSeconds;
    final timer = Timer.periodic(const Duration(seconds: 1), (t) {
      left--;
      tick.value = (move: playerMoves, left: left);
      if (left <= 0) t.cancel();
    });
    return timer.cancel;
  }, [playerMoves]);

  final left = tick.value.move == playerMoves ? tick.value.left : undoWindow.inSeconds;
  final open = playerMoves > 0 && closedAt.value != playerMoves && left > 0;
  return (secondsLeft: open ? left : null, close: () => closedAt.value = playerMoves);
}
