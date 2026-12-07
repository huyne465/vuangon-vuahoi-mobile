import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';
import '../../domain/entities/bag.dart';

Uri directionsUri(double lat, double lng) =>
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

/// "Chỉ đường" to the store in the phone's maps app, a link under the address (in line with [InfoRow] text).
/// Hidden when the store has no coordinates.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final point = store.point;
    if (point == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(left: 20.r + 12.w, bottom: 6.h), // InfoRow's icon and gap
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => sl<ExternalLauncher>().open(directionsUri(point.lat, point.lng)),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 48)),
          icon: const Icon(Icons.directions_outlined),
          label: const Text('Chỉ đường'),
        ),
      ),
    );
  }
}
