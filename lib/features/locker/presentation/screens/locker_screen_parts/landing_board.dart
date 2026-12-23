part of '../locker_screen.dart';

/// The preview's board a moment before its last X, which then lands with the previewed effect. A new key plays it again.
class _LandingBoard extends HookWidget {
  const _LandingBoard({super.key});

  static const _delay = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final landed = useState(false);
    useEffect(() => Timer(_delay, () => landed.value = true).cancel, const []);
    return MiniBoard(
      board: landed.value ? stageBoard : stageBoardBeforeLastMove,
      lastMove: landed.value ? stageBoardLastMove : null,
    );
  }
}
