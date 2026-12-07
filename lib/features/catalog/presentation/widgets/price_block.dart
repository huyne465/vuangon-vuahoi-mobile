import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/pill.dart';
import '../../domain/entities/bag.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Struck-through original price over the discount and the sale price.
/// [large] (detail screen): big sale price with the struck original beside it, a "Tiết kiệm" pill below.
class PriceBlock extends StatelessWidget {
  const PriceBlock({super.key, required this.bag, this.large = false});
  final Bag bag;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (large) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8.w, children: [
          Text(
            formatVnd(bag.salePrice),
            style: text.headlineMedium?.copyWith(
              fontFamily: 'BeVietnamPro',
              fontWeight: FontWeight.w700,
              color: AppColors.primaryStrong,
              fontFeatures: _tabular,
            ),
          ),
          Text(
            formatVnd(bag.originalPrice),
            style: text.bodyMedium?.copyWith(
              color: AppColors.muted,
              decoration: TextDecoration.lineThrough,
              fontFeatures: _tabular,
            ),
          ),
        ]),
        SizedBox(height: 6.h),
        Pill('Tiết kiệm ${formatVnd(bag.originalPrice - bag.salePrice)}'),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
      Text(
        formatVnd(bag.originalPrice),
        style: text.bodySmall?.copyWith(
          color: AppColors.muted,
          decoration: TextDecoration.lineThrough,
          fontFeatures: _tabular,
        ),
      ),
      // Wrap, not Row: with large text the price drops under the badge instead of overflowing.
      Wrap(alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, spacing: 6.w, children: [
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(6.r)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
            child: Text('-${bag.discountPercent}%',
                style: text.labelSmall?.copyWith(color: AppColors.primaryStrong, fontWeight: FontWeight.w700)),
          ),
        ),
        Text(
          formatVnd(bag.salePrice),
          style: text.titleMedium?.copyWith(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w700,
            color: AppColors.primaryStrong,
            fontFeatures: _tabular,
          ),
        ),
      ]),
    ]);
  }
}
