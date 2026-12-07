import 'package:flutter/material.dart';

import '../../../../core/widgets/pill.dart';

class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.quantityLeft});
  final int quantityLeft;

  @override
  Widget build(BuildContext context) {
    final last = quantityLeft == 1;
    return Pill(last ? 'Chỉ còn 1 túi' : 'Còn $quantityLeft túi', tone: last ? PillTone.solid : PillTone.light);
  }
}
