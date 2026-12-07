import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Rests [child] at [tilt] degrees. With [animate] it slams down once, the web's stamp motion: drops from
/// 2.1× while turning 28° further, bounces to rest, a ring of [ringColor] spreads out and the phone taps.
/// [delay] staggers several stamps; still when the phone asks for less motion.
class StampSlam extends StatefulWidget {
  const StampSlam({
    super.key,
    required this.child,
    required this.ringColor,
    this.tilt = 0,
    this.animate = false,
    this.delay = Duration.zero,
  });
  final Widget child;
  final Color ringColor;
  final double tilt;
  final bool animate;
  final Duration delay;

  @override
  State<StampSlam> createState() => _StampSlamState();
}

class _StampSlamState extends State<StampSlam> with SingleTickerProviderStateMixin {
  static const _twist = -28 * math.pi / 180;
  static const _wait = 350; // ms for the screen to settle before the stamp falls
  static const _fall = 180, _bounce = 220, _spread = 450;

  late final AnimationController _c;
  late final Animation<double> _drop, _ring, _scale;
  late final double _hit; // the stamp touches the paper
  var _started = false;

  @override
  void initState() {
    super.initState();
    final lead = _wait + widget.delay.inMilliseconds;
    final total = lead + _fall + _bounce + 230;
    double at(int ms) => ms / total;
    _hit = at(lead + _fall);
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: total));
    _drop = CurvedAnimation(parent: _c, curve: Interval(at(lead), _hit, curve: Curves.easeInCubic));
    _ring = CurvedAnimation(parent: _c, curve: Interval(_hit, at(lead + _fall + _spread), curve: Curves.easeOut));
    _scale = TweenSequence([
      TweenSequenceItem(tween: ConstantTween(2.1), weight: lead.toDouble()),
      TweenSequenceItem(tween: Tween(begin: 2.1, end: 0.9).chain(CurveTween(curve: Curves.easeInCubic)), weight: _fall.toDouble()),
      TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: _bounce.toDouble()),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: (total - lead - _fall - _bounce).toDouble()),
    ]).animate(_c);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      return;
    }
    void buzz() {
      if (_c.value < _hit) return;
      _c.removeListener(buzz);
      HapticFeedback.mediumImpact();
    }

    _c
      ..addListener(buzz)
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tilt = widget.tilt * math.pi / 180;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final drop = _drop.value;
        final spread = _ring.value;
        return Stack(clipBehavior: Clip.none, children: [
          if (spread > 0 && spread < 1)
            Positioned.fill(
              child: Opacity(
                opacity: 0.9 * (1 - spread),
                child: Transform.scale(
                  scale: 1 + 0.48 * spread,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: widget.ringColor, width: 2),
                    ),
                  ),
                ),
              ),
            ),
          Opacity(
            opacity: drop,
            child: Transform.translate(
              offset: Offset(0, -8 * (1 - drop)),
              child: Transform.rotate(
                angle: tilt + _twist * (1 - drop),
                child: Transform.scale(scale: _scale.value, child: child),
              ),
            ),
          ),
        ]);
      },
    );
  }
}
