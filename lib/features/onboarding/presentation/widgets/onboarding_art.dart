import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';

/// One per onboarding page; later the Rive artboard names (Discover, Reserve, Pickup, Cancel).
enum OnboardingScene {
  discover(Icons.shopping_bag_outlined),
  reserve(Icons.touch_app_outlined),
  pickup(Icons.qr_code_2),
  cancel(Icons.event_busy_outlined);

  const OnboardingScene(this.icon);
  final IconData icon;
}

/// The picture above an onboarding page. Static for now; the 360:300 box is the future Rive artboard's.
class OnboardingArt extends StatelessWidget {
  const OnboardingArt(this.scene, {super.key});
  final OnboardingScene scene;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 360 / 300,
        child: Center(
          child: Container(
            width: 160.r,
            height: 160.r,
            decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
            child: Icon(scene.icon, size: 84.r, color: AppColors.primaryStrong),
          ),
        ),
      ),
    );
  }
}
