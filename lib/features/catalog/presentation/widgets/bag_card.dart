import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/tag.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../domain/entities/bag.dart';
import 'bag_image.dart';
import 'price_block.dart';
import 'stock_badge.dart';

/// Shared by the card's photo and the bag detail's, so the photo flies between them.
String bagPhotoHeroTag(String bagId) => 'bag-photo-$bagId';

class BagCard extends StatelessWidget {
  const BagCard({super.key, required this.bag, required this.onTap, this.distance});
  final Bag bag;

  /// "850 m" when the phone's position is known.
  final String? distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final store = [bag.store.name, ?bag.store.district, ?distance].join(' · ');
    final saving = bag.originalPrice - bag.salePrice;
    return PressScale(
      child: Card(
        margin: EdgeInsets.only(bottom: 16.h),
        elevation: 0,
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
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
                    // Flies into the bag detail, so its photo is there at once while the large one loads.
                    Hero(tag: bagPhotoHeroTag(bag.id), child: BagImage(url: bag.imageMd)),
                    Positioned(
                      left: 12.w,
                      right: 12.w,
                      top: 12.h,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(child: StockBadge(quantityLeft: bag.quantityLeft)),
                          if (saving > 0) ...[
                            SizedBox(width: 8.w),
                            Flexible(child: Tag('Tiết kiệm ${formatVnd(saving)}')),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      bag.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
                    ),
                    SizedBox(height: 12.h),
                    // Wrap, not Row: with large text the price drops under the pickup time instead of overflowing.
                    // Full width, or Wrap shrinks to its children and spaceBetween has nothing to spread.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 12.w,
                        runSpacing: 8.h,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule, size: 16.r, color: AppColors.muted),
                              SizedBox(width: 6.w),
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
      ),
    );
  }
}
