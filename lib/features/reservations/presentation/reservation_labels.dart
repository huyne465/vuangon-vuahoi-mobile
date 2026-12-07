import 'package:flutter/material.dart';

import '../../../core/constants/themes/app_theme.dart';
import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../../../core/utils/formatters.dart';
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

/// Ticket screen header and the line under it, by status. Unknown statuses read neutrally.
String ticketHeadline(Reservation r) => switch (r.status) {
      'reserved' => 'Đã giữ túi cho bạn',
      'pending_payment' => 'Đang giữ chỗ chờ thanh toán',
      'expired' => 'Hết hạn giữ chỗ',
      'refund_due' => 'Đang hoàn tiền',
      'refunded' => 'Đã hoàn tiền',
      'cancelled' => 'Đã hủy giữ túi',
      'no_show' => 'Bạn đã không đến nhận túi',
      'picked_up' => 'Đã nhận túi',
      _ => 'Trạng thái vé chưa rõ',
    };

String ticketSubline(Reservation r) => switch (r.status) {
      'reserved' => 'Đưa mã QR này cho quán khi nhận túi.',
      'pending_payment' => switch (r.holdExpiresAt) {
          final t? => 'Thanh toán trước ${vnHm(t)}, ${vnDay(t)} để giữ túi.',
          _ => 'Hoàn tất thanh toán để giữ túi.',
        },
      'expired' => 'Bạn chưa thanh toán kịp, túi đã được mở bán lại.',
      'refund_due' => 'Thanh toán đến sau khi hết hạn giữ chỗ. Bạn sẽ được hoàn tiền.',
      'refunded' => 'Tiền đã được hoàn về tài khoản bạn dùng để thanh toán.',
      'cancelled' => 'Túi đã được mở bán lại cho người khác.',
      'no_show' => 'Vé đã hết hạn.',
      'picked_up' => 'Quán đã xác nhận bạn nhận túi.',
      _ => 'Cập nhật ứng dụng để xem trạng thái vé này.',
    };

/// The chip on a ticket card: label, text color, background.
(String, Color, Color) ticketChip(Reservation r, DateTime now) {
  final ok = AppColors.success.withValues(alpha: 0.1);
  return switch (r.status) {
    'cancelled' => ('Đã hủy', AppColors.muted, AppColors.surface),
    'no_show' => ('Không đến nhận', AppColors.muted, AppColors.surface),
    'picked_up' => ('Đã nhận', AppColors.success, ok),
    'pending_payment' => ('Chờ thanh toán', AppColors.primaryStrong, AppColors.soft),
    'expired' => ('Hết hạn giữ chỗ', AppColors.muted, AppColors.surface),
    'refund_due' => ('Chờ hoàn tiền', AppColors.primaryStrong, AppColors.soft),
    'refunded' => ('Đã hoàn tiền', AppColors.muted, AppColors.surface),
    'reserved' when r.isUpcoming(now) => ('Đã giữ', AppColors.success, ok),
    'reserved' => ('Hết giờ nhận', AppColors.muted, AppColors.surface),
    _ => ('Không xác định', AppColors.muted, AppColors.surface),
  };
}
