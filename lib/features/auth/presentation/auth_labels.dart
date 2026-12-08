import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';

/// What to say when signing in fails, keyed on Supabase Auth's error codes.
String signInError(Failure failure) => switch (failure) {
      ServerFailure(code: 'otp_expired') => 'Mã không đúng hoặc đã hết hạn. Kiểm tra lại, hoặc bấm "Gửi lại mã".',
      ServerFailure(code: 'invalid_credentials') => 'Email hoặc mật khẩu không đúng.',
      ServerFailure(code: 'over_email_send_rate_limit' || 'over_request_rate_limit') =>
        'Bạn vừa yêu cầu mã. Đợi khoảng một phút rồi thử lại.',
      ServerFailure(code: 'email_address_invalid') => 'Email này không nhận được mã. Kiểm tra lại địa chỉ.',
      _ => failureHint(failure),
    };

/// What to say when a step of deleting the account fails.
String deleteError(Failure failure) => switch (failure) {
      ServerFailure(code: 'REAUTH_REQUIRED') => 'Cần xác nhận lại bằng mã mới. Bấm "Gửi mã xác nhận" để tiếp tục.',
      ServerFailure(code: 'user_not_found' || 'otp_disabled') => 'Không gửi được mã tới email này.',
      _ => signInError(failure),
    };

// Form checks, run before anything is sent. The API checks name and phone again.

String? emailError(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Nhập email của bạn.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Email chưa đúng, ví dụ: ten@gmail.com';
  return null;
}

String? codeError(String? value) =>
    RegExp(r'^\d{6,10}$').hasMatch(value?.trim() ?? '') ? null : 'Nhập các chữ số trong email.';

String? passwordError(String? value) => (value ?? '').isEmpty ? 'Nhập mật khẩu.' : null;

String? nameError(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Nhập họ và tên.';
  if (name.length > 80) return 'Tối đa 80 ký tự.';
  return null;
}

/// Vietnamese mobile numbers, as the API accepts them: 0 or +84, then 9 digits starting 3, 5, 7, 8 or 9.
String? phoneError(String? value) =>
    RegExp(r'^(?:\+?84|0)[35789]\d{8}$').hasMatch((value ?? '').replaceAll(RegExp(r'[\s.-]'), ''))
        ? null
        : 'Nhập số di động Việt Nam, ví dụ 0912 345 678.';
