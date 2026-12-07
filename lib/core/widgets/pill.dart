import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/themes/app_theme.dart';

/// What a [Pill] says by its colour: brand (orange), success (green), warning (amber), neutral (grey),
/// and three for laying over photos: light (white), dark (ink) and solid (orange).
enum PillTone { brand, success, warning, neutral, light, dark, solid }

/// A small rounded label ("Còn 5 phần", "Tiết kiệm 48.000 đ", "00:54 – 01:30"), optionally led by a dot or an icon.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = PillTone.brand, this.dot = false, this.icon});
  final String text;
  final PillTone tone;
  final bool dot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      PillTone.brand => (AppColors.primaryStrong, AppColors.soft),
      PillTone.success => (AppColors.success, AppColors.successSoft),
      PillTone.warning => (AppColors.warningInk, AppColors.warningSoft),
      PillTone.neutral => (AppColors.muted, AppColors.surface),
      PillTone.light => (AppColors.ink, Colors.white),
      PillTone.dark => (Colors.white, AppColors.ink.withValues(alpha: 0.82)),
      PillTone.solid => (Colors.white, AppColors.primaryStrong),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (dot) ...[
            DecoratedBox(
              decoration: BoxDecoration(color: tone == PillTone.light ? AppColors.primaryStrong : fg, shape: BoxShape.circle),
              child: SizedBox.square(dimension: 6.r),
            ),
            SizedBox(width: 6.w),
          ] else if (icon != null) ...[
            Icon(icon, size: 14.r, color: fg),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ]),
      ),
    );
  }
}
