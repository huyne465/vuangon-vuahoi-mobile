import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/splash_overlay.dart';
import 'stamp_slam.dart';

/// "TÚI ĐÃ CỨU": bags this buyer picked up, as stamps in 3 holes on an orange card (the web's stamp card).
/// The holes cycle: bag 1-3 fill them, bag 4 starts a fresh card with one stamp. A stamp added while the card
/// is up (a pickup reloads the list) slams down; the ones already there when the card first shows stay quiet.
class DailyPassCard extends StatefulWidget {
  /// [held] is the number of bags rescued (the name stays for the onboarding demo); [saved] is VND saved.
  const DailyPassCard({super.key, required this.held, this.saved = 0});
  final int held;
  final int saved;

  @override
  State<DailyPassCard> createState() => _DailyPassCardState();
}

class _DailyPassCardState extends State<DailyPassCard> {
  static const _holes = 3;
  static const _tilts = [-7.0, 6.0, -5.0];

  /// Stamps drawn for [n] bags: 0, then 1..3 repeating.
  static int _filled(int n) => n <= 0 ? 0 : (n - 1) % _holes + 1;
  static int _cycle(int n) => n <= 0 ? 0 : (n - 1) ~/ _holes;

  late int _quiet = _filled(widget.held); // stamps below this index appeared without a slam

  @override
  void didUpdateWidget(DailyPassCard old) {
    super.didUpdateWidget(old);
    final f = _filled(widget.held);
    if (widget.held > old.held && _cycle(widget.held) != _cycle(old.held)) {
      _quiet = 0; // a new card: its first stamp slams
    } else if (f < _quiet) {
      _quiet = f;
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.held;
    final filled = _filled(n);
    final cycle = _cycle(n);
    final text = Theme.of(context).textTheme;
    final white = Colors.white;
    final headline = n == 0 ? 'Cứu túi đầu tiên tối nay' : 'Bạn đã cứu $n túi';
    final subline = 'Tiết kiệm ${formatVnd(widget.saved)}';
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Túi đã cứu: $headline. $subline.',
      child: Container(
        margin: EdgeInsets.only(top: 8.h, bottom: 8.h),
        padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.r),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryStrong],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFFA63612), offset: Offset(0, 4)),
            BoxShadow(color: Color(0x94C3441B), offset: Offset(0, 16), blurRadius: 28, spreadRadius: -16),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TÚI ĐÃ CỨU',
              style: text.labelMedium?.copyWith(color: white, fontWeight: FontWeight.w800, letterSpacing: 1.2),
            ),
            SizedBox(height: 8.h),
            Text(headline, style: text.headlineSmall?.copyWith(color: white)),
            SizedBox(height: 2.h),
            Text(subline, style: text.bodySmall?.copyWith(color: white.withValues(alpha: 0.88))),
            SizedBox(height: 14.h),
            // Holes up to 68.r, smaller when the card is narrow (the onboarding demo draws it in a small box).
            LayoutBuilder(
              builder: (context, box) {
                final hole = (box.maxWidth - 16.w * (_holes - 1)) / _holes;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var i = 0; i < _holes; i++)
                      SizedBox.square(
                        dimension: hole.clamp(0, 68.r).toDouble(),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // A hole punched into the card.
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x80501400), Color(0x33781E00)],
                                ),
                              ),
                            ),
                            if (i < filled)
                              Padding(
                                padding: EdgeInsets.all(4.r),
                                child: StampSlam(
                                  key: ValueKey('stamp-$cycle-$i'),
                                  animate: i >= _quiet,
                                  delay: Duration(milliseconds: 70 * (i - _quiet).clamp(0, _holes)),
                                  tilt: _tilts[i],
                                  ringColor: white,
                                  child: const _Sticker(),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// One stamp: the brand bag on a white round sticker.
class _Sticker extends StatelessWidget {
  const _Sticker();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white,
      boxShadow: [BoxShadow(color: Color(0x40501400), blurRadius: 4, offset: Offset(0, 2))],
    ),
    child: ClipOval(
      child: Transform.scale(scale: 1.35, child: Image.asset(splashLogo, fit: BoxFit.cover)),
    ),
  );
}
