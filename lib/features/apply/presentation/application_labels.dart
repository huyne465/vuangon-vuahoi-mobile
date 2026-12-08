import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';

/// What to say when sending the application fails, keyed on the API's error codes.
String applyError(Failure failure) => switch (failure) {
  ServerFailure(code: 'APPLICATION_PENDING') =>
    'Bạn đã có hồ sơ đang chờ duyệt. Xem trạng thái trong Tài khoản.',
  ServerFailure(code: 'ALREADY_SELLER') =>
    'Tài khoản này đã có quán. Mở tab Quán của tôi để quản lý.',
  ServerFailure(code: 'BAD_PHOTO') =>
    'Ảnh không dùng được. Chọn ảnh JPG, PNG hoặc WebP khác.',
  ServerFailure(code: 'PAYLOAD_TOO_LARGE') =>
    'Ảnh quá lớn (tối đa 5MB mỗi ảnh). Chọn ảnh nhỏ hơn.',
  ServerFailure(code: 'BAD_REQUEST') =>
    'Thông tin chưa hợp lệ. Kiểm tra lại các ô và ảnh rồi gửi lại.',
  _ => 'Chưa gửi được hồ sơ. ${failureHint(failure)}',
};

String? requiredLength(
  String? value,
  String what, {
  required int min,
  required int max,
}) {
  final n = (value ?? '').trim().length;
  if (n == 0) return 'Nhập $what.';
  final cap = '${what[0].toUpperCase()}${what.substring(1)}';
  if (n < min) {
    return '$cap cần ít nhất $min ký tự.';
  }
  if (n > max) {
    return '$cap tối đa $max ký tự.';
  }
  return null;
}

/// A store phone: 9-11 digits (mobile or landline), spaces, dots, dashes and a leading + allowed.
String? storePhoneError(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Nhập số điện thoại của quán.';
  final digits = v
      .replaceAll(RegExp(r'[\s.\-]'), '')
      .replaceFirst(RegExp(r'^\+'), '');
  return RegExp(r'^\d{9,11}$').hasMatch(digits)
      ? null
      : 'Nhập số điện thoại 9–11 chữ số, ví dụ 0912 345 678.';
}

/// Digits only, as the API wants them.
String phoneDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

/// "08/12/2026", the Vietnam calendar day.
String applicationDate(DateTime t) {
  final vn = t.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(vn.day)}/${two(vn.month)}/${vn.year}';
}
