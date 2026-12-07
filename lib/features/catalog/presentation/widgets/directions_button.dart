import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';
import '../../domain/entities/bag.dart';

Uri directionsUri(double lat, double lng) =>
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');

/// "Chỉ đường" to the store in the phone's maps app. Hidden when the store has no coordinates.
class DirectionsButton extends StatelessWidget {
  const DirectionsButton({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final point = store.point;
    if (point == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: () => sl<ExternalLauncher>().open(directionsUri(point.lat, point.lng)),
        style: OutlinedButton.styleFrom(minimumSize: Size(0, buttonHeight(48))),
        icon: const Icon(Icons.directions_outlined),
        label: const Text('Chỉ đường'),
      ),
    );
  }
}
