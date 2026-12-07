import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/utils/formatters.dart';

void main() {
  test('formatVnd uses dots and the đ sign', () {
    expect(formatVnd(29000), '29.000đ');
    expect(formatVnd(1500000), '1.500.000đ');
    expect(formatVnd(500), '500đ');
  });

  test('times are shown in Vietnam time whatever the phone timezone', () {
    expect(vnHm(DateTime.parse('2026-12-07T12:00:00.000Z')), '19:00');
    expect(vnHm(DateTime.parse('2026-12-07T17:05:00.000Z')), '00:05');
  });

  test('a time range reads start–end in Vietnam time', () {
    expect(vnRange(DateTime.parse('2026-12-07T12:00:00Z'), DateTime.parse('2026-12-07T14:00:00Z')), '19:00–21:00');
  });
}
