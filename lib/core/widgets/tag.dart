import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/themes/app_theme.dart';

/// Fill of a [Tag]; white text passes 4.5:1 on each. [ink] is for laying over photos.
enum TagTone { brand, success, ink }

/// A price tag: solid fill, small corners, white bold text. Use sparingly (1-2 per screen).
/// No automatic uppercase, so money keeps its lowercase "đ".
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.tone = TagTone.brand});
  final String text;
  final TagTone tone;

  @override
  Widget build(BuildContext context) {
    final bg = switch (tone) {
      TagTone.brand => AppColors.primaryStrong,
      TagTone.success => AppColors.success,
      TagTone.ink => AppColors.ink.withValues(alpha: 0.85),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4.r)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ),
    );
  }
}

/// Small letter-spaced label with no box ("HÔM NAY · BỮA TỐI CUỐI NGÀY"). Pass [text] already uppercased.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.dot = false});
  final String text;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (dot) ...[
        DecoratedBox(
          decoration: const BoxDecoration(color: AppColors.primaryStrong, shape: BoxShape.circle),
          child: SizedBox.square(dimension: 6.r),
        ),
        SizedBox(width: 6.w),
      ],
      Flexible(
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.primaryStrong,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
        ),
      ),
    ]);
  }
}
