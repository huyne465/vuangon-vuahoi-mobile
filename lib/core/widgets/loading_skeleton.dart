import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// First-load placeholder: [child] is built from the real widgets with sample
/// data and painted as grey bones. Shimmers unless the user asked for reduced
/// motion. Screen readers hear "Đang tải" once; the sample text is hidden.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Đang tải',
        child: ExcludeSemantics(
          child: Skeletonizer(
            effect: MediaQuery.disableAnimationsOf(context) ? const SolidColorEffect() : const ShimmerEffect(),
            child: child,
          ),
        ),
      );
}
