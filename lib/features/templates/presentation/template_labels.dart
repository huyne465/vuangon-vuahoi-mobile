import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';

/// Highest price the API accepts for a bag.
const maxPriceVnd = 2000000;

/// "29.000", "29 000" or "29000" → 29000; null when there are no digits.
int? parseVnd(String? text) {
  final digits = (text ?? '').replaceAll(RegExp(r'\D'), '');
  return digits.isEmpty ? null : int.tryParse(digits);
}

String? templateNameError(String? v) {
  final name = v?.trim() ?? '';
  if (name.isEmpty) return 'Nhập tên túi.';
  if (name.length > 80) return 'Tối đa 80 ký tự.';
  return null;
}

String? priceError(String? v) {
  final price = parseVnd(v);
  if (price == null || price <= 0) return 'Nhập giá, ví dụ 29000.';
  if (price > maxPriceVnd) return 'Giá tối đa 2.000.000đ.';
  return null;
}

String templateError(Failure failure) => switch (failure) {
  ServerFailure(code: 'TEMPLATE_NAME_CONFLICT') => 'Quán đã có túi mẫu trùng tên này.',
  ServerFailure(code: 'PAYLOAD_TOO_LARGE') => 'Ảnh lớn hơn 5 MB. Chọn ảnh khác.',
  ServerFailure(code: 'UNSUPPORTED_IMAGE_TYPE') => 'Chỉ nhận ảnh JPG hoặc PNG.',
  ServerFailure(code: 'SERVICE_UNAVAILABLE') => 'Máy chủ chưa lưu được ảnh. Thử lại sau ít phút.',
  ServerFailure(code: 'FORBIDDEN') => 'Chỉ chủ quán sửa được túi mẫu.',
  ServerFailure(code: 'BAD_REQUEST') => 'Thông tin chưa hợp lệ. Kiểm tra tên và giá.',
  _ => failureHint(failure),
};
