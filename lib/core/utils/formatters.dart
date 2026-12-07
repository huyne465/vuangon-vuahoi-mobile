/// 29000 → "29.000đ"
String formatVnd(int amount) {
  final digits = amount.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return '$outđ';
}

/// Vietnam wall-clock time (UTC+7, no DST), whatever timezone the phone is set to.
String vnHm(DateTime t) {
  final vn = t.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(vn.hour)}:${two(vn.minute)}';
}

/// "19:00–21:00"
String vnRange(DateTime start, DateTime end) => '${vnHm(start)}–${vnHm(end)}';
