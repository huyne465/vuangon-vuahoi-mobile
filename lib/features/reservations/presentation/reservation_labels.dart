
import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../../../core/widgets/tag.dart';
import '../../../core/utils/formatters.dart';
import '../domain/entities/reservation.dart';

/// What to say when a booking fails, keyed on the API's error codes.
String reserveError(Failure failure) => switch (failure) {
      ServerFailure(code: 'STOCK_UNAVAILABLE') => 'Không còn đủ túi bạn chọn. Số túi còn lại vừa được cập nhật.',
      ServerFailure(code: 'BAG_UNAVAILABLE') => 'Túi này vừa hết giờ đặt hoặc quán tạm dừng.',
      ServerFailure(code: 'NOT_FOUND') => 'Túi này không còn mở bán.',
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
      ServerFailure(code: 'CANCEL_NOT_ALLOWED') => 'Vé đã thanh toán không thể hủy.',
      ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy vé này.',
      _ => 'Chưa hủy được. ${failureHint(failure)}',
    };

/// What to say when sending a problem report fails.
String issueError(Failure failure) => switch (failure) {
      ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy vé này.',
      ServerFailure(code: 'NOT_PICKED_UP') => 'Bạn chỉ báo lỗi được sau khi đã nhận túi.',
      ServerFailure(code: 'ISSUE_WINDOW_CLOSED') => 'Đã quá 2 giờ sau khi nhận túi nên không báo lỗi được nữa.',
      ServerFailure(code: 'ISSUE_EXISTS') => 'Bạn đã báo lỗi cho túi này rồi.',
      ServerFailure(code: 'BAD_PHOTO') => 'Ảnh không dùng được. Chọn ảnh JPG hoặc PNG khác.',
      ServerFailure(code: 'PAYLOAD_TOO_LARGE') => 'Ảnh quá lớn (tối đa 5MB). Chọn ảnh nhỏ hơn.',
      ServerFailure(code: 'BAD_REQUEST') => 'Thêm ảnh JPG/PNG và mô tả lỗi (tối đa 1000 ký tự).',
      ServerFailure(code: 'SERVICE_UNAVAILABLE') => 'Chưa gửi được lúc này. Thử lại sau ít phút.',
      _ => 'Chưa gửi được. ${failureHint(failure)}',
    };

/// The line on a ticket once a problem report was sent.
String issueLine(ReservationIssue issue) => switch (issue.status) {
      'pending' => 'Đã gửi báo lỗi · đang chờ duyệt',
      'approved' => 'Báo lỗi được duyệt · đã hoàn tiền',
      'rejected' => (issue.note ?? '').isEmpty ? 'Báo lỗi không được duyệt' : 'Báo lỗi không được duyệt: ${issue.note}',
      _ => 'Đã gửi báo lỗi',
    };

String _cancelReason(String? reason) => switch (reason) {
      'sold_out' => 'Quán đã hết túi',
      'closed' => 'Quán đóng cửa',
      'other' => 'Lý do khác',
      _ => '',
    };

/// Ticket screen header and the line under it, by status. Unknown statuses read neutrally.
String ticketHeadline(Reservation r) => r.isCancelledByStore ? 'Quán đã hủy đơn' : switch (r.status) {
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

String ticketSubline(Reservation r) {
  if (!r.isCancelledByStore) return _statusSubline(r);
  final refund = switch (r.status) { 'refund_due' => 'Đang hoàn tiền', 'refunded' => 'Đã hoàn tiền', _ => '' };
  final line = [_cancelReason(r.cancelReason), refund].where((p) => p.isNotEmpty).join(' · ');
  return line.isEmpty ? _statusSubline(r) : line;
}

String _statusSubline(Reservation r) => switch (r.status) {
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

/// The label on a ticket card: text, and a [TagTone] only for the two live states (else plain muted text).
(String, TagTone?) ticketChip(Reservation r, DateTime now) => r.isCancelledByStore ? ('Quán đã hủy', null) : switch (r.status) {
      'cancelled' => ('Đã hủy', null),
      'no_show' => ('Không đến nhận', null),
      'picked_up' => ('Đã nhận', null),
      'pending_payment' => ('Chờ thanh toán', TagTone.brand),
      'expired' => ('Hết hạn giữ chỗ', null),
      'refund_due' => ('Chờ hoàn tiền', null),
      'refunded' => ('Đã hoàn tiền', null),
      'reserved' when r.isUpcoming(now) && r.isCash => ('Tiền mặt', TagTone.brand),
      'reserved' when r.isUpcoming(now) && r.paymentMethod == 'online' => ('Đã thanh toán', TagTone.success),
      'reserved' when r.isUpcoming(now) => ('Đã giữ', TagTone.success),
      'reserved' => ('Hết giờ nhận', null),
      _ => ('Không xác định', null),
    };
