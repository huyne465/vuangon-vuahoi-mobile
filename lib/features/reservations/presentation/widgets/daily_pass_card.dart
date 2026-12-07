import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/widgets/splash_overlay.dart';
import '../../domain/entities/reservation.dart';
import 'stamp_slam.dart';

/// "Thẻ túi hôm nay": today's [maxBagsPerDay] bags as holes on an orange card (the web's stamp card), one
/// stamp per bag held. A stamp added while the card is up (each booking reloads the list) slams down;
/// the ones already there when the card first shows, and cancels lifting stamps off, stay quiet.
class DailyPassCard extends StatefulWidget {
  const DailyPassCard({super.key, required this.held});
  final int held;

  @override
  State<DailyPassCard> createState() => _DailyPassCardState();
}

class _DailyPassCardState extends State<DailyPassCard> {
  static const _tilts = [-7.0, 6.0, -5.0];
  late int _quiet = widget.held; // stamps below this index appeared without a slam

  @override
  void didUpdateWidget(DailyPassCard old) {
    super.didUpdateWidget(old);
    if (widget.held < _quiet) _quiet = widget.held;
  }

  @override
  Widget build(BuildContext context) {
    final held = widget.held.clamp(0, maxBagsPerDay);
    final left = maxBagsPerDay - held;
    final text = Theme.of(context).textTheme;
    final white = Colors.white;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Thẻ túi hôm nay: đã giữ $held trên $maxBagsPerDay túi, còn $left túi.',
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
            Row(
              children: [
                Expanded(
                  child: Text(
                    'THẺ TÚI HÔM NAY',
                    style: text.labelMedium?.copyWith(color: white, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(color: white, borderRadius: BorderRadius.circular(999)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
                    child: Text(
                      '$held/$maxBagsPerDay',
                      style: text.labelLarge?.copyWith(
                        color: AppColors.primaryStrong,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              left == 0 ? 'Đủ $maxBagsPerDay túi hôm nay' : 'Còn $left túi hôm nay',
              style: text.headlineSmall?.copyWith(color: white),
            ),
            SizedBox(height: 2.h),
            Text(
              left == 0
                  ? 'Mai giữ tiếp được $maxBagsPerDay túi mới.'
                  : 'Mỗi ngày giữ tối đa $maxBagsPerDay túi, lượt mới lúc 0h.',
              style: text.bodySmall?.copyWith(color: white.withValues(alpha: 0.88)),
            ),
            SizedBox(height: 14.h),
            // Holes up to 68.r, smaller when the card is narrow (the onboarding demo draws it in a small box).
            LayoutBuilder(
              builder: (context, box) {
                final hole = (box.maxWidth - 16.w * (maxBagsPerDay - 1)) / maxBagsPerDay;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var i = 0; i < maxBagsPerDay; i++)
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
                            if (i < held)
                              Padding(
                                padding: EdgeInsets.all(4.r),
                                child: StampSlam(
                                  key: ValueKey('stamp-$i'),
                                  animate: i >= _quiet,
                                  delay: Duration(milliseconds: 70 * (i - _quiet).clamp(0, maxBagsPerDay)),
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
