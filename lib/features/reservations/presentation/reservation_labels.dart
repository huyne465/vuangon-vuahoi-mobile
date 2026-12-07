import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../domain/entities/reservation.dart';

/// What to say when a booking fails, keyed on the API's error codes.
String reserveError(Failure failure) => switch (failure) {
      ServerFailure(code: 'STOCK_UNAVAILABLE') => 'Không còn đủ túi bạn chọn. Số túi còn lại vừa được cập nhật.',
      ServerFailure(code: 'BAG_UNAVAILABLE') => 'Túi này vừa hết giờ đặt hoặc quán tạm dừng.',
      ServerFailure(code: 'NOT_FOUND') => 'Túi này không còn mở bán.',
      ServerFailure(code: 'DAILY_QUOTA_EXCEEDED') => 'Mỗi ngày bạn giữ được tối đa 3 túi.',
      ServerFailure(code: 'IDEMPOTENCY_CONFLICT') => 'Bạn vừa giữ túi này rồi. Xem lại trong Vé của tôi.',
      ServerFailure(code: 'PROFILE_REQUIRED') => 'Thêm họ tên và số điện thoại trong Tài khoản để giữ túi.',
      _ => 'Chưa giữ được túi. ${failureHint(failure)}',
    };

/// Failures after which the bag on screen is out of date (stock or status changed).
bool bagChanged(Failure failure) =>
    failure is ServerFailure && const {'STOCK_UNAVAILABLE', 'BAG_UNAVAILABLE', 'NOT_FOUND'}.contains(failure.code);

/// "7K3M9QXP" → "7K3M 9QXP", easier to read out at the counter.
String ticketCode(String code) => code.length == 8 ? '${code.substring(0, 4)} ${code.substring(4)}' : code;

/// What to say when cancelling fails.
String cancelError(Failure failure) => switch (failure) {
      ServerFailure(code: 'CANCEL_WINDOW_CLOSED') => 'Đã tới giờ nhận túi nên không hủy được nữa.',
      ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy vé này.',
      _ => 'Chưa hủy được. ${failureHint(failure)}',
    };

/// Ticket screen header and the line under it, by status.
String ticketHeadline(Reservation r) =>
    r.isCancelled
    ? 'Đã hủy giữ túi'
    : r.isNoShow
        ? 'Bạn đã không đến nhận túi'
        : (r.isPickedUp ? 'Đã nhận túi' : 'Đã giữ túi cho bạn');

String ticketSubline(Reservation r) => r.isCancelled
    ? 'Túi đã được mở bán lại cho người khác.'
    : r.isNoShow
        ? 'Vé đã hết hạn.'
        : (r.isPickedUp ? 'Quán đã xác nhận bạn nhận túi.' : 'Đưa mã QR này cho quán khi nhận túi.');
