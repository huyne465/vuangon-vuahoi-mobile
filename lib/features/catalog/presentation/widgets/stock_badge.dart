import 'package:flutter/material.dart';

import '../../../../core/constants/themes/app_theme.dart';

class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.quantityLeft});
  final int quantityLeft;

  @override
  Widget build(BuildContext context) {
    final last = quantityLeft == 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: last ? AppColors.primaryStrong : Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          last ? 'Chỉ còn 1 túi' : 'Còn $quantityLeft túi',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: last ? Colors.white : AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}
