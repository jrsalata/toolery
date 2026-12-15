import 'package:flutter/material.dart';
import 'package:toolery/breathingExercises/phase.dart';

/// Animated circle that expands and contracts to guide the user's breathing.
///
/// The outer circle is fixed in size and provides a reference boundary. The
/// inner circle animates between a fraction of that size (representing empty
/// lungs) and the full outer diameter (representing full lungs).
///
/// The animation duration matches the current phase's duration so that the
/// circle reaches its target size exactly when the phase ends. During a hold
/// phase [Duration.zero] is used so the circle snaps to its target immediately
/// and stays there for the hold period.
///
/// Parameters:
/// - [currentPhase]: The active [Phase], or `null` when the exercise is idle.
/// - [displayScale]: The target scale for the inner circle, in the range
///   `[0.0, 1.0]` where `1.0` fills the outer circle completely.
/// - [minScale]: The minimum inner-circle scale (default `0.10`). Override
///   for testing or visual customisation.
/// - [baseSize]: Optional fixed size for the outer circle. Defaults to 75% of
///   the device's shortest side, clamped to `[120, 420]` logical pixels.
class BreathingVisualizer extends StatelessWidget {
  /// The phase currently being executed, used to determine animation duration.
  final Phase? currentPhase;

  /// Target scale of the inner circle in `[0.0, 1.0]`.
  final double displayScale;

  /// Minimum inner-circle scale (the "empty lungs" position).
  final double minScale;

  /// Optional fixed outer-circle diameter in logical pixels.
  final double? baseSize;

  const BreathingVisualizer({
    super.key,
    required this.currentPhase,
    required this.displayScale,
    this.minScale = 0.10,
    this.baseSize,
  });

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    final double resolvedBase = (baseSize ?? (shortest * 0.75))
        .clamp(120.0, 420.0)
        .toDouble();

    final isHold = currentPhase?.type == PhaseType.hold;
    final duration = isHold
        ? Duration.zero
        : Duration(seconds: (currentPhase?.seconds ?? 1).clamp(1, 120));
    final desiredScale = displayScale;

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: resolvedBase,
          height: resolvedBase,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        _ScaleCircle(
          curve: Curves.easeInOutQuad,
          duration: duration,
          size: resolvedBase * desiredScale,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ],
    );
  }
}

/// Circle that animates its diameter to [size] over [duration].
///
/// Unlike [AnimatedContainer], the controller uses
/// [AnimationBehavior.preserve] so the animation still plays when the system
/// "reduce animations" accessibility setting is enabled. The breathing guide
/// is functional rather than decorative: its timing conveys when to inhale
/// and exhale, so it must not be collapsed to an instant jump.
class _ScaleCircle extends StatefulWidget {
  final double size;
  final Duration duration;
  final Curve curve;
  final Color color;

  const _ScaleCircle({
    required this.size,
    required this.duration,
    required this.curve,
    required this.color,
  });

  @override
  State<_ScaleCircle> createState() => _ScaleCircleState();
}

class _ScaleCircleState extends State<_ScaleCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _from;
  late double _to;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      animationBehavior: AnimationBehavior.preserve,
    );
    _from = _to = widget.size;
  }

  @override
  void didUpdateWidget(_ScaleCircle old) {
    super.didUpdateWidget(old);
    if (widget.size == _to) return;
    final current = _currentSize();
    _from = current;
    _to = widget.size;
    if (widget.duration == Duration.zero) {
      _controller.value = 1.0;
    } else {
      _controller.duration = widget.duration;
      _controller.forward(from: 0.0);
    }
  }

  double _currentSize() {
    final t = widget.curve.transform(_controller.value);
    return _from + (_to - _from) * t;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final size = _controller.isAnimating || _controller.value < 1.0
            ? _currentSize()
            : _to;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
        );
      },
    );
  }
}
