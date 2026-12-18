part of '../victory_celebration.dart';

/// Bursts going off one after another, looping. Reduced motion freezes the loop on a frame where several are open.
class _Fireworks extends StatefulWidget {
  const _Fireworks();

  @override
  State<_Fireworks> createState() => _FireworksState();
}

class _FireworksState extends State<_Fireworks> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: _FireworksPainter.loop);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock
        ..stop()
        ..value = _FireworksPainter.stillFrame;
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _FireworksPainter(_clock), size: Size.infinite),
  );
}
