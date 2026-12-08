import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
import '../../../reservations/presentation/widgets/ticket_stamp.dart';
import 'onboarding_art.dart';

/// A mini version of the app's own screens, played as a ~4 s loop with a virtual finger tapping through the
/// steps. Shown whenever Rive cannot be. Decorative (the page title and body say the same in words).
/// Reduced motion: the final frame, still. [loop] false (tests): plays once, then stops.
class OnboardingDemo extends StatefulWidget {
  const OnboardingDemo(this.scene, {super.key, required this.active});
  final OnboardingScene scene;
  final bool active;

  /// Tests switch this off so `pumpAndSettle` is not kept waiting by a loop.
  static bool loop = true;

  @override
  State<OnboardingDemo> createState() => _OnboardingDemoState();
}

/// The mini UI is laid out at this size, then scaled to the window with a FittedBox: system text size and
/// screen size never reflow it.
const _w = 340.0, _h = 330.0;

class _OnboardingDemoState extends State<OnboardingDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  final _stack = GlobalKey();
  final _keys = {for (final n in const ['a', 'b', 'c']) n: GlobalKey()};
  final _spots = <String, Offset>{};
  String? _mode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(OnboardingDemo old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final mode = reduce ? 'still' : (widget.active ? 'play' : 'idle');
    if (mode == _mode) return;
    _mode = mode;
    switch (mode) {
      case 'still':
        _c.value = 1;
      case 'play':
        OnboardingDemo.loop ? _c.repeat() : _c.forward(from: 0);
      default:
        _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Where each finger target sits inside the (unscaled) mini UI, read once the first frame is laid out.
  void _measure() {
    final root = _stack.currentContext?.findRenderObject() as RenderBox?;
    if (root == null) return;
    final found = <String, Offset>{};
    _keys.forEach((name, key) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        found[name] = box.localToGlobal(box.size.center(Offset.zero), ancestor: root);
      }
    });
    if (found.length != _spots.length || found.entries.any((e) => _spots[e.key] != e.value)) {
      setState(() => _spots..clear()..addAll(found));
    }
  }

  // Finger plan per scene: target, when it arrives and when it taps (both as 0..1 of the timeline).
  List<(String, double, double)> get _plan => switch (widget.scene) {
        OnboardingScene.discover => const [('a', 0.5, 0.58)],
        OnboardingScene.reserve => const [('b', 0.15, 0.3), ('c', 0.62, 0.8)],
        OnboardingScene.pickup => const [],
        OnboardingScene.report => const [('a', 0.2, 0.32), ('b', 0.58, 0.7)],
      };

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _measure() : null);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x1F182420), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: Material(
              color: Colors.white,
              child: FittedBox(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: _w,
                  height: _h,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) => Stack(key: _stack, clipBehavior: Clip.none, children: [
                      Positioned.fill(child: Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 0), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: SizedBox(width: _w - 32, child: _scene(_c.value))))),
                      if (_plan.isNotEmpty && _spots.isNotEmpty) _finger(_c.value),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---- finger ----

  Widget _finger(double t) {
    var from = const Offset(_w - 40, _h + 10);
    var pos = from;
    var ripple = 0.0;
    var left = 0.0; // the end of the previous tap
    for (final (name, arrive, tap) in _plan) {
      final to = _spots[name];
      if (to == null) continue;
      if (t < arrive) {
        pos = Offset.lerp(from, to, Curves.easeInOutCubic.transform(((t - left) / (arrive - left)).clamp(0.0, 1.0)))!;
        break;
      }
      pos = to;
      ripple = ((t - tap) / 0.14).clamp(0.0, 1.0);
      from = to;
      left = tap + 0.06;
      if (t < left) break;
    }
    const d = 28.0;
    return Positioned(
      left: pos.dx - d / 2,
      top: pos.dy - d / 2,
      child: IgnorePointer(
        child: SizedBox.square(
          dimension: d,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            if (ripple > 0 && ripple < 1)
              Opacity(
                opacity: 1 - ripple,
                child: Container(
                  width: d * (1 + ripple * 1.2),
                  height: d * (1 + ripple * 1.2),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.ink, width: 2)),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.ink.withValues(alpha: 0.4)),
              child: const SizedBox.square(dimension: d),
            ),
          ]),
        ),
      ),
    );
  }

  // ---- helpers ----

  static double _p(double t, double a, double b, [Curve curve = Curves.easeOutCubic]) => curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  Widget _slideUp(double t, double a, double b, Widget child) {
    final p = _p(t, a, b);
    return Opacity(opacity: p, child: Transform.translate(offset: Offset(0, 40 * (1 - p)), child: child));
  }

  Widget _scene(double t) => switch (widget.scene) {
        OnboardingScene.discover => _discover(t),
        OnboardingScene.reserve => _reserve(t),
        OnboardingScene.pickup => _pickup(t),
        OnboardingScene.report => _report(t),
      };

  // ---- scenes ----

  Widget _discover(double t) {
    // Press in on the first card once the finger taps it, then back out.
    final press = 1 - 0.04 * (_p(t, 0.58, 0.66) - _p(t, 0.7, 0.8));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      KeyedSubtree(
        key: _keys['a'],
        child: _slideUp(
          t,
          0.04,
          0.24,
          Transform.scale(
            scale: press,
            child: _MiniBag(
              asset: 'assets/onboarding/bag-dinner.webp',
              left: 'Còn 4 túi',
              store: 'Bếp Nhà Sương Sớm · Quận 1',
              name: 'Túi bữa tối đầm ấm',
              pickup: 'Nhận 17:00–19:00',
              was: 120000,
              price: 80000,
              saving: Transform.scale(
                scale: _p(t, 0.3, 0.44, Curves.easeOutBack),
                alignment: Alignment.centerLeft,
                child: const _SaveTag('Tiết kiệm 40.000đ'),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      _slideUp(
        t,
        0.14,
        0.34,
        const _MiniBag(
          asset: 'assets/onboarding/bag-bakery.webp',
          left: 'Còn 2 túi',
          store: 'Lò Bánh Mây Chiều · Quận 3',
          name: 'Túi bánh ngọt cuối ngày',
          pickup: 'Nhận 18:30–20:00',
          was: 90000,
          price: 54000,
        ),
      ),
    ]);
  }

  Widget _reserve(double t) {
    final pick = _p(t, 0.3, 0.4, Curves.easeOut); // 0: "1 phần ăn" selected, 1: "2 phần ăn"
    final total = 47000 + ((94000 - 47000) * _p(t, 0.34, 0.56, Curves.easeOut)).round();
    final press = 1 - 0.05 * (_p(t, 0.8, 0.86) - _p(t, 0.88, 0.96));
    Widget option(String key, int n, double selected) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: KeyedSubtree(
            key: _keys[key],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Color.lerp(Colors.white, AppColors.soft, selected),
                border: Border.all(color: Color.lerp(AppColors.line, AppColors.primary, selected)!, width: 1 + selected),
              ),
              child: Row(children: [
                Expanded(child: Text('$n phần ăn', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink))),
                Text(formatVnd(47000 * n), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryStrong)),
              ]),
            ),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Chọn số phần', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
      const SizedBox(height: 8),
      option('a', 1, 1 - pick),
      option('b', 2, pick),
      option('x', 3, 0),
      const SizedBox(height: 4),
      Row(children: [
        const Expanded(child: Text('Tổng', style: TextStyle(fontSize: 14, color: AppColors.muted))),
        Text(formatVnd(total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink, fontFeatures: [FontFeature.tabularFigures()])),
      ]),
      const SizedBox(height: 10),
      KeyedSubtree(
        key: _keys['c'],
        child: Transform.scale(
          scale: press,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.primaryStrong, borderRadius: BorderRadius.circular(14)),
            child: ValueListenableBuilder<bool>(
              valueListenable: sl<AppConfig>().paymentsOn,
              builder: (_, online, _) => Text(online ? 'Giữ túi & thanh toán' : 'Đặt giữ 0đ', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _pickup(double t) {
    final scan = _p(t, 0.5, 0.74, Curves.easeInOut);
    final received = t >= 0.8;
    return _slideUp(
      t,
      0.0,
      0.14,
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x14182420), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Column(children: [
          const Text('Vé nhận túi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
          const SizedBox(height: 10),
          Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            SizedBox.square(
              dimension: 130,
              child: Stack(children: [
                QrImageView(data: 'demo', size: 130, padding: EdgeInsets.zero, backgroundColor: Colors.white),
                if (scan > 0 && scan < 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 130 * scan - 1.5,
                    child: Container(
                      height: 3,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        boxShadow: [BoxShadow(color: Color(0x88E55A2B), blurRadius: 8, spreadRadius: 1)],
                      ),
                    ),
                  ),
              ]),
            ),
            if (t >= 0.2)
              Positioned(
                right: -64,
                bottom: -12,
                child: TicketStamp(
                  key: ValueKey(received),
                  label: received ? 'ĐÃ NHẬN' : 'ĐÃ GIỮ',
                  color: received ? AppColors.success : AppColors.primaryStrong,
                  animate: true,
                ),
              ),
          ]),
          const SizedBox(height: 12),
          const Text('7K3M 9QXP', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 3, color: AppColors.ink)),
        ]),
      ),
    );
  }

  Widget _report(double t) {
    final sheet = t >= 0.36;
    final sent = t >= 0.76;
    const bold = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: const Row(children: [
          Expanded(child: Text('Túi bữa tối đầm ấm', style: bold)),
          Text('ĐÃ NHẬN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.success)),
        ]),
      ),
      KeyedSubtree(
        key: _keys['a'],
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text('Báo lỗi túi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primaryStrong)),
        ),
      ),
      if (sheet)
        _slideUp(
          t,
          0.36,
          0.48,
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/onboarding/bag-dinner.webp', width: 52, height: 52, fit: BoxFit.cover, cacheWidth: 104, errorBuilder: (_, _, _) => const SizedBox.square(dimension: 52)),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text('Ảnh túi', style: bold)),
              KeyedSubtree(
                key: _keys['b'],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                  decoration: BoxDecoration(color: AppColors.primaryStrong, borderRadius: BorderRadius.circular(12)),
                  child: const Text('Gửi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ]),
          ),
        ),
      if (sent)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('Đã gửi · đang chờ duyệt', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.success)),
        ),
    ]);
  }
}

// ---- mini bag card (the look of BagCard, at demo size) ----

class _SaveTag extends StatelessWidget {
  const _SaveTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: AppColors.primaryStrong, borderRadius: BorderRadius.circular(4)), // the app's price tag
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
        ),
      );
}

class _MiniBag extends StatelessWidget {
  const _MiniBag({
    required this.asset,
    required this.left,
    required this.store,
    required this.name,
    required this.pickup,
    required this.was,
    required this.price,
    this.saving,
  });
  final String asset, left, store, name, pickup;
  final int was, price;
  final Widget? saving;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x14182420), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 100,
            height: 112,
            child: Stack(fit: StackFit.expand, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(asset, fit: BoxFit.cover, cacheWidth: 200, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.soft)),
              ),
              Positioned(
                left: 6,
                top: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.ink.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    child: Text(left, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 112,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(store, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 3),
                Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                const Spacer(),
                if (saving != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: saving)),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(
                    formatVnd(was),
                    style: const TextStyle(fontSize: 11, color: AppColors.muted, decoration: TextDecoration.lineThrough),
                  ),
                  const SizedBox(width: 6),
                  Text(formatVnd(price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primaryStrong)),
                ])),
              ]),
            ),
          ),
        ]),
      );
}
