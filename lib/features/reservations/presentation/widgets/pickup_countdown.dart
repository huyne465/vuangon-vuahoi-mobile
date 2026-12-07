import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/pill.dart';

/// "Chờ ca mở nhận" and HH:MM:SS tiles counting down to [pickupStart]; once it arrives, "Đang mở nhận".
/// Ticks with a 1s timer (no Ticker, so a settling test does not wait on it).
class PickupCountdown extends StatefulWidget {
  const PickupCountdown({super.key, required this.pickupStart});
  final DateTime pickupStart;

  @override
  State<PickupCountdown> createState() => _PickupCountdownState();
}

class _PickupCountdownState extends State<PickupCountdown> with WidgetsBindingObserver {
  late Duration _left = widget.pickupStart.difference(DateTime.now());
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left <= Duration.zero) return _timer?.cancel();
      setState(() => _left -= const Duration(seconds: 1)); // counted, so it also runs under fake time
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Backgrounded timers drift: re-read the clock when the app comes back.
    if (state == AppLifecycleState.resumed) setState(() => _left = widget.pickupStart.difference(DateTime.now()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_left <= Duration.zero) {
      return Align(alignment: Alignment.centerLeft, child: Pill('Đang mở nhận · đến ${vnHm(widget.pickupStart)}', tone: PillTone.success, dot: true));
    }
    final h = _left.inHours, m = _left.inMinutes % 60, s = _left.inSeconds % 60;
    final label = h > 0 ? 'Còn $h giờ $m phút tới giờ nhận' : (m > 0 ? 'Còn $m phút $s giây tới giờ nhận' : 'Còn $s giây tới giờ nhận');
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10.w, runSpacing: 4.h, children: [
          const Pill('Chờ ca mở nhận', tone: PillTone.warning, dot: true),
          Text('Giờ Việt Nam · GMT+7', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted)),
        ]),
        SizedBox(height: 12.h),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Unit(value: h, label: 'GIỜ', reduce: reduce),
            _Colon(),
            _Unit(value: m, label: 'PHÚT', reduce: reduce),
            _Colon(),
            _Unit(value: s, label: 'GIÂY', reduce: reduce),
          ]),
        ),
      ]),
    );
  }
}

class _Colon extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 6.w),
        child: SizedBox(
          height: 48.h,
          child: Center(child: Text(':', style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: AppColors.primary))),
        ),
      );
}

class _Unit extends StatelessWidget {
  const _Unit({required this.value, required this.label, required this.reduce});
  final int value;
  final String label;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final digits = value.toString().padLeft(2, '0');
    return Column(children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) SizedBox(width: 4.w),
          _Digit(digits[i], reduce: reduce),
        ],
      ]),
      SizedBox(height: 4.h),
      Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.muted, letterSpacing: 0.8)),
    ]);
  }
}

class _Digit extends StatelessWidget {
  const _Digit(this.digit, {required this.reduce});
  final String digit;
  final bool reduce;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: AppColors.line),
          boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: SizedBox(
          width: 34.w,
          height: 48.h,
          child: ClipRect(
            child: AnimatedSwitcher(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween(begin: const Offset(0, -0.6), end: Offset.zero).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Center(
                key: ValueKey(digit),
                child: Text(
                  digit,
                  style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.w800, color: AppColors.primary, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
            ),
          ),
        ),
      );
}
