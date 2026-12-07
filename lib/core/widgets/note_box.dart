import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/themes/app_theme.dart';

/// A tinted note under an action ("Thanh toán tại cửa hàng khi nhận túi · Không thu tiền trước"):
/// brand orange for how a booking works, warning amber for what to have ready.
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, this.warning = false, this.textAlign = TextAlign.center});
  final String text;
  final bool warning;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final fg = warning ? AppColors.warningInk : AppColors.primaryStrong;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: warning ? const Color(0xFFFFF8E6) : AppColors.soft,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: warning ? const Color(0xFFF2DFA8) : AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        child: Text(
          text,
          textAlign: textAlign,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.w600, height: 1.4),
        ),
      ),
    );
  }
}
