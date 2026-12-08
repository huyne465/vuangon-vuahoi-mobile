import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/themes/app_theme.dart';
import '../error/failures.dart';

/// What to tell the user about a [Failure]. The technical detail is already in the log.
String failureHint(Failure failure) => switch (failure) {
      NetworkFailure() => 'Kiểm tra kết nối mạng rồi thử lại.',
      _ => 'Máy chủ đang bận. Thử lại sau ít phút.',
    };

/// Empty, error and "gone" states: icon, title, one line of help, optional action.
class StatusMessage extends StatelessWidget {
  const StatusMessage({super.key, required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Full width: a Scaffold body gives loose constraints, so without this the
    // column hugs its widest line and sits against the left edge.
    final content = Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16.w, 72.h, 16.w, 0),
      child: Column(children: [
        Icon(icon, size: 40.r, color: AppColors.muted),
        SizedBox(height: 16.h),
        Text(title, textAlign: TextAlign.center, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 6.h),
        Text(body, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        if (action != null) ...[SizedBox(height: 16.h), action!],
      ]),
    );
    // Scroll only when the parent gives a bounded height (large text on a short screen).
    return LayoutBuilder(
      builder: (_, c) => c.hasBoundedHeight ? SingleChildScrollView(child: content) : content,
    );
  }
}
