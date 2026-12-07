import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// A rubber stamp on the ticket ("ĐÃ GIỮ", "ĐÃ NHẬN"). With [animate] it slams down once, like the
/// web's stamp card: drops from 2.1× while turning, bounces to rest, a ring spreads out, the phone taps.
/// Decorative: the headline beside it already says the same, so screen readers skip it.
class TicketStamp extends StatefulWidget {
  const TicketStamp({super.key, required this.label, required this.color, this.animate = false});
  final String label;
  final Color color;
  final bool animate;

  @override
  State<TicketStamp> createState() => _TicketStampState();
}

class _TicketStampState extends State<TicketStamp> with SingleTickerProviderStateMixin {
  static const _tilt = -12 * math.pi / 180;
  static const _twist = -28 * math.pi / 180;
  static const _hit = 0.53; // the stamp touches the ticket; 0–0.35 waits for the screen to slide in

  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  late final _drop = CurvedAnimation(parent: _c, curve: const Interval(0.35, _hit, curve: Curves.easeInCubic));
  late final _ring = CurvedAnimation(parent: _c, curve: const Interval(0.55, 1, curve: Curves.easeOut));
  late final _scale = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(2.1), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 2.1, end: 0.9).chain(CurveTween(curve: Curves.easeInCubic)), weight: 18),
    TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: 22),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 25),
  ]).animate(_c);
  var _started = false;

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
    final color = widget.color;
    final size = 68.r;
    final ring = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 2)),
      child: SizedBox.square(dimension: size),
    );
    final face = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.06),
        border: Border.all(color: color, width: 2),
      ),
      child: Padding(
        padding: EdgeInsets.all(3.r),
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color)),
          child: Padding(
            padding: EdgeInsets.all(8.r),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown, // a fixed circle: large text shrinks to fit instead of spilling out
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontSize: 13.sp, fontWeight: FontWeight.w800, letterSpacing: 1.5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final drop = _drop.value;
            final spread = _ring.value;
            return Stack(clipBehavior: Clip.none, children: [
              if (spread > 0 && spread < 1)
                Opacity(
                  opacity: 0.9 * (1 - spread),
                  child: Transform.scale(scale: 1 + 0.48 * spread, child: Transform.rotate(angle: _tilt, child: ring)),
                ),
              Opacity(
                opacity: drop,
                child: Transform.translate(
                  offset: Offset(0, -8 * (1 - drop)),
                  child: Transform.rotate(
                    angle: _tilt + _twist * (1 - drop),
                    child: Transform.scale(scale: _scale.value, child: face),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
