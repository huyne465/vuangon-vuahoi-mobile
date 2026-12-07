import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';
import '../../domain/entities/bag.dart';

Uri directionsUri(double lat, double lng) => Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

/// "Chỉ đường" to the store in the phone's maps app: a small pill at the end of the address [InfoRow].
/// Hidden when the store has no coordinates.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final point = store.point;
    if (point == null) return const SizedBox.shrink();
    // Capped so large text wraps the label instead of pushing the address off the row.
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 120.w),
      child: FilledButton.tonalIcon(
        onPressed: () => sl<ExternalLauncher>().open(directionsUri(point.lat, point.lng)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.soft,
          foregroundColor: AppColors.primaryStrong,
          minimumSize: const Size(0, 36), // tap area still 48 (padded tap target)
          padding: EdgeInsets.symmetric(horizontal: 12.w),
        ),
        icon: Icon(Icons.directions_outlined, size: 18.r),
        label: const Text('Chỉ đường'),
      ),
    );
  }
}
