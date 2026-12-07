import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/themes/app_theme.dart';

/// A plain note under an action ("Thanh toán tại cửa hàng khi nhận túi · Không thu tiền trước"):
/// a small icon and muted text behind a 2px orange bar; [warning] swaps the icon to a payment one.
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, this.warning = false});
  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.primary, width: 2))),
      child: Padding(
        padding: EdgeInsets.only(left: 10.w, top: 2.h, bottom: 2.h),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: EdgeInsets.only(top: 1.h),
            child: Icon(warning ? Icons.payments_outlined : Icons.info_outline, size: 16.r, color: AppColors.primaryStrong),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted, height: 1.4)),
          ),
        ]),
      ),
    );
  }
}
