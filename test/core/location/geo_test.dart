import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/location/geo.dart';

void main() {
  const hcmc = GeoPoint(10.7769, 106.7009);
  const hanoi = GeoPoint(21.0285, 105.8542);
  const paris = GeoPoint(48.8566, 2.3522);
  const london = GeoPoint(51.5074, -0.1278);

  test('haversine matches known city pairs within 1%', () {
    expect(distanceMeters(hcmc, hanoi), closeTo(1139000, 11390));
    expect(distanceMeters(paris, london), closeTo(343500, 3435));
    expect(distanceMeters(hcmc, hcmc), 0);
  });

  test('formats distance with a Vietnamese decimal comma', () {
    expect(formatDistance(850), '850 m');
    expect(formatDistance(3), '10 m');
    expect(formatDistance(1234), '1,2 km');
    expect(formatDistance(12400), '12 km');
  });
}
