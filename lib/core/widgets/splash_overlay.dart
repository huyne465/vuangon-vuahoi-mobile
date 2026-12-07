import 'package:flutter/material.dart';

import '../constants/themes/app_theme.dart';

/// The logo the native splash shows; `main` decodes it before the first frame.
const splashLogo = 'assets/brand/icon-foreground.png';

/// Takes over from the native splash on a cold start: the logo (drawn where Android 12+ draws it,
/// 288 dp in the middle of white) shrinks and rises, the name and a line rise in under it, then it
/// all fades out over the app, which has been loading underneath. Never blocks a tap; skipped when the
/// phone asks for less motion. Timing and curve from the web's hero (vnvhHeroEnter / vnvhTextRise).
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});
  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> with SingleTickerProviderStateMixin {
  static const _ease = Cubic(0.22, 1, 0.36, 1);

  late final AnimationController _c;
  late final _logo = CurvedAnimation(parent: _c, curve: const Interval(0, 0.39, curve: _ease));
  late final _name = CurvedAnimation(parent: _c, curve: const Interval(0.1, 0.56, curve: _ease));
  late final _line = CurvedAnimation(parent: _c, curve: const Interval(0.17, 0.62, curve: _ease));
  late final _exit = CurvedAnimation(parent: _c, curve: const Interval(0.74, 1, curve: Curves.easeIn));
  var _started = false;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(() => _done = true);
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.disableAnimationsOf(context) ? _done = true : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// [dy]: logical pixels below the middle of the screen; [t]: 0 hidden → 1 in place (rises 10).
  Widget _rise(Animation<double> t, double dy, Widget child) => Transform.translate(
        offset: Offset(0, dy + 10 * (1 - t.value)),
        child: Opacity(opacity: t.value, child: child),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Same Stack before and after, so the app under it keeps its state when the splash goes.
    return Stack(fit: StackFit.expand, children: [
      widget.child,
      if (!_done)
        IgnorePointer(
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Opacity(
                opacity: 1 - _exit.value,
                child: Transform.scale(
                  scale: 1 + 0.04 * _exit.value,
                  child: ColoredBox(
                    color: Colors.white,
                    child: Stack(alignment: Alignment.center, children: [
                      Transform.translate(
                        offset: Offset(0, -40 * _logo.value),
                        child: Transform.scale(
                          scale: 1 - 0.18 * _logo.value,
                          child: Image.asset(splashLogo, width: 288, height: 288),
                        ),
                      ),
                      _rise(
                        _name,
                        72,
                        Text('Vừa Ngon Vừa Hời', style: text.headlineMedium?.copyWith(color: AppColors.primaryStrong)),
                      ),
                      _rise(
                        _line,
                        108,
                        Text(
                          'Túi đồ ăn tươi cuối ngày, giá hời',
                          style: text.bodyMedium?.copyWith(color: AppColors.muted),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}
