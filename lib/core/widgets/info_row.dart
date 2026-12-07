import 'package:flutter/material.dart';

import '../constants/themes/app_theme.dart';

/// Icon, one line of fact, optional muted line under it (pickup time, address, stock, ...).
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: AppColors.primaryStrong),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: text.bodyLarge?.copyWith(color: AppColors.ink)),
            if (subtitle != null) Text(subtitle!, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
          ]),
        ),
      ]),
    );
  }
}
