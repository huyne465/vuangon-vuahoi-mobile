import 'package:flutter/material.dart';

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
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(children: [
        Icon(icon, size: 40, color: AppColors.muted),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ]),
    );
  }
}
