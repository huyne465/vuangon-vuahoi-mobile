import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/themes/app_theme.dart';

/// Bag photo, cached on disk and decoded at display size. While it loads: [preview] (a smaller copy the
/// list already cached) if given, else a shimmering block; a fallback if it fails. `assets/…` paths are
/// bundled images (the onboarding demo).
class BagImage extends StatelessWidget {
  const BagImage({super.key, required this.url, this.preview});
  final String url;

  /// A smaller copy of the same photo already in the cache, shown until [url] arrives.
  final String? preview;

  /// Tests replace the network-backed image (it needs a disk cache and sockets).
  @visibleForTesting
  static Widget Function(String url)? testBuilder;

  Widget get _fallback => ColoredBox(
    color: AppColors.soft,
    child: Center(child: Icon(Icons.shopping_bag_outlined, size: 40.r, color: AppColors.primary)),
  );

  /// A shimmering block the size of the photo; still when the phone asks for less motion.
  static Widget loading(BuildContext context) => Skeletonizer.zone(
    effect: MediaQuery.disableAnimationsOf(context) ? const SolidColorEffect() : const ShimmerEffect(),
    child: const Bone(width: double.infinity, height: double.infinity),
  );

  @override
  Widget build(BuildContext context) {
    if (Skeletonizer.maybeOf(context)?.enabled ?? false) return const ColoredBox(color: AppColors.surface);
    if (url.startsWith('assets/')) {
      return Image.asset(url, fit: BoxFit.cover, excludeFromSemantics: true, errorBuilder: (_, _, _) => _fallback);
    }
    final stub = testBuilder;
    if (stub != null) return stub(url);
    // Decode at screen width, not the file's full size nor the box's: a hero flight resizes the box every
    // frame, and a per-frame width would re-decode (and flash) the photo all the way. One width also lets
    // the card and the detail share the decoded medium photo.
    final width = (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round();
    Widget network(String src, {required PlaceholderWidgetBuilder placeholder, required LoadingErrorWidgetBuilder onError}) =>
        CachedNetworkImage(
          imageUrl: src,
          fit: BoxFit.cover,
          memCacheWidth: width,
          fadeInDuration: const Duration(milliseconds: 150),
          fadeOutDuration: const Duration(milliseconds: 150),
          imageBuilder: (context, provider) => Image(image: provider, fit: BoxFit.cover, excludeFromSemantics: true),
          placeholder: placeholder,
          errorWidget: onError,
        );
    final first = preview;
    if (first == null) return network(url, placeholder: (context, _) => loading(context), onError: (context, _, _) => _fallback);
    // The small copy sits underneath and the large one fades in over it. As a placeholder it would cross-fade
    // out while the large one faded in, and half-way through both were see-through: a white flash.
    return Stack(fit: StackFit.expand, children: [
      network(first, placeholder: (context, _) => loading(context), onError: (context, _, _) => _fallback),
      network(url, placeholder: (_, _) => const SizedBox.shrink(), onError: (_, _, _) => const SizedBox.shrink()),
    ]);
  }
}
