import 'package:flutter/material.dart';

import '../../../../core/constants/themes/app_theme.dart';

/// Bag photo with a calm placeholder while loading and a fallback if it fails.
class BagImage extends StatelessWidget {
  const BagImage({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) => Image.network(
        url,
        fit: BoxFit.cover,
        excludeFromSemantics: true, // the bag name next to it says what it is
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const ColoredBox(color: AppColors.surface),
        errorBuilder: (context, error, stack) => const ColoredBox(
          color: AppColors.soft,
          child: Center(child: Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.primary)),
        ),
      );
}
