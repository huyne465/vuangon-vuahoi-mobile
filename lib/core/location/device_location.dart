import 'package:dartz/dartz.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'geo.dart';

/// Why there is no position. The position itself stays on the phone: it is never sent or logged.
enum LocationProblem { off, denied, deniedForever }

/// Port for the phone's coarse location. Asks for permission only when [current] is called.
abstract class DeviceLocation {
  Future<Either<LocationProblem, GeoPoint>> current();

  /// Opens the system screen where the user can fix [problem].
  Future<void> openSettings(LocationProblem problem);
}

class GeolocatorDeviceLocation implements DeviceLocation {
  @override
  Future<Either<LocationProblem, GeoPoint>> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) return const Left(LocationProblem.off);
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) return const Left(LocationProblem.deniedForever);
    if (permission == LocationPermission.denied) return const Left(LocationProblem.denied);
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 10)),
      );
      return Right(GeoPoint(p.latitude, p.longitude));
    } catch (_) {
      return const Left(LocationProblem.off); // no fix in time: same advice as "location off"
    }
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    problem == LocationProblem.deniedForever ? await Geolocator.openAppSettings() : await Geolocator.openLocationSettings();
  }
}

/// Port for opening a link in another app (maps).
abstract class ExternalLauncher {
  Future<bool> open(Uri url);
}

class UrlExternalLauncher implements ExternalLauncher {
  @override
  Future<bool> open(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);
}
