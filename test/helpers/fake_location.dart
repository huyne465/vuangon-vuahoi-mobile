import 'package:dartz/dartz.dart';
import 'package:vuangon_vuahoi/core/location/device_location.dart';
import 'package:vuangon_vuahoi/core/location/geo.dart';

/// Answers [result] and counts how often it was asked (so tests can prove nothing asks at launch).
class FakeDeviceLocation implements DeviceLocation {
  FakeDeviceLocation([this.result = const Left(LocationProblem.denied)]);
  Either<LocationProblem, GeoPoint> result;
  int asked = 0;
  LocationProblem? settingsOpenedFor;

  @override
  Future<Either<LocationProblem, GeoPoint>> current() async {
    asked++;
    return result;
  }

  @override
  Future<void> openSettings(LocationProblem problem) async => settingsOpenedFor = problem;
}

class FakeExternalLauncher implements ExternalLauncher {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }
}
