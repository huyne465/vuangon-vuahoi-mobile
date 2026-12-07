import 'dart:math';

import 'package:equatable/equatable.dart';

class GeoPoint extends Equatable {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  @override
  List<Object?> get props => [lat, lng];

  // Never print coordinates: they must not reach logs.
  @override
  String toString() => 'GeoPoint';
}

/// Great-circle distance in metres (haversine, spherical earth: within 0.5% of the real figure).
double distanceMeters(GeoPoint a, GeoPoint b) {
  const earthRadius = 6371000.0;
  double rad(double deg) => deg * pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h = pow(sin(dLat / 2), 2) + cos(rad(a.lat)) * cos(rad(b.lat)) * pow(sin(dLng / 2), 2);
  return 2 * earthRadius * asin(sqrt(h));
}

/// 850 -> "850 m", 1234 -> "1,2 km", 12400 -> "12 km" (Vietnamese decimal comma).
String formatDistance(double meters) {
  final m = (meters / 10).round() * 10; // phone location is coarse; 10 m steps are honest enough
  if (m < 1000) return '${m < 10 ? 10 : m} m';
  final km = meters / 1000;
  return km >= 10 ? '${km.round()} km' : '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
}
