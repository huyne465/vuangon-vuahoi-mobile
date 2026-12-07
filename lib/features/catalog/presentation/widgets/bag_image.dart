import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/themes/app_theme.dart';

/// Bag photo, cached on disk and decoded at display size, with a calm
/// placeholder while loading and a fallback if it fails.
class BagImage extends StatelessWidget {
  const BagImage({super.key, required this.url});
  final String url;

  /// Tests replace the network-backed image (it needs a disk cache and sockets).
  @visibleForTesting
  static Widget Function(String url)? testBuilder;

  Widget get _fallback => ColoredBox(
    color: AppColors.soft,
    child: Center(child: Icon(Icons.shopping_bag_outlined, size: 40.r, color: AppColors.primary)),
  );

  @override
  Widget build(BuildContext context) {
    if (Skeletonizer.maybeOf(context)?.enabled ?? false) return const ColoredBox(color: AppColors.surface);
    final stub = testBuilder;
    if (stub != null) return stub(url);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) => CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        // Decode at the size it is shown, not the file's full resolution.
        memCacheWidth: box.hasBoundedWidth ? (box.maxWidth * dpr).round() : null,
        fadeInDuration: const Duration(milliseconds: 150),
        fadeOutDuration: const Duration(milliseconds: 150),
        imageBuilder: (context, provider) => Image(image: provider, fit: BoxFit.cover, excludeFromSemantics: true),
        placeholder: (context, url) => const ColoredBox(color: AppColors.surface),
        errorWidget: (context, url, error) => _fallback,
      ),
    );
  }
}
