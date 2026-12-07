import 'package:flutter/material.dart';

import '../../../../core/widgets/tag.dart';

class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.quantityLeft});
  final int quantityLeft;

  @override
  Widget build(BuildContext context) {
    final last = quantityLeft == 1;
    return Tag(last ? 'Chỉ còn 1 túi' : 'Còn $quantityLeft túi', tone: last ? TagTone.brand : TagTone.ink);
  }
}
