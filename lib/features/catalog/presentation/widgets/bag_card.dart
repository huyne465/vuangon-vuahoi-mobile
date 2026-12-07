import 'package:flutter/material.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/bag.dart';
import 'bag_image.dart';
import 'price_block.dart';
import 'stock_badge.dart';

class BagCard extends StatelessWidget {
  const BagCard({super.key, required this.bag, required this.onTap});
  final Bag bag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final store = bag.store.district == null ? bag.store.name : '${bag.store.name} · ${bag.store.district}';
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  BagImage(url: bag.imageMd),
                  Positioned(left: 12, top: 12, child: StockBadge(quantityLeft: bag.quantityLeft)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bag.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                  const SizedBox(height: 12),
                  // Wrap, not Row: with large text the price drops under the pickup time instead of overflowing.
                  // Full width, or Wrap shrinks to its children and spaceBetween has nothing to spread.
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.schedule, size: 16, color: AppColors.muted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Nhận ${vnRange(bag.pickupStart, bag.pickupEnd)}',
                                style: text.bodyMedium?.copyWith(color: AppColors.ink),
                              ),
                            ),
                          ],
                        ),
                        PriceBlock(bag: bag),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grey card shape shown before the first answer arrives.
class BagCardSkeleton extends StatelessWidget {
  const BagCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
      width: width,
      height: 12,
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: DecoratedBox(
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
            ),
          ),
          bar(120),
          bar(220),
          bar(160),
        ],
      ),
    );
  }
}
