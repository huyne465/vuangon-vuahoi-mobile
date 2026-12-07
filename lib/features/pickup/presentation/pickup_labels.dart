import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../domain/entities/pickup_check.dart';

String pickupStateLabel(PickupState s) => switch (s) {
      PickupState.eligible => 'Hợp lệ',
      PickupState.early => 'Chưa tới giờ nhận',
      PickupState.expired => 'Đã quá giờ nhận',
      PickupState.alreadyPicked => 'Vé đã được nhận',
      PickupState.cancelled => 'Vé đã hủy',
      PickupState.unpaid => 'Chưa thanh toán',
      PickupState.unknown => 'Không xác định được vé',
    };

const unpaidHint = 'Khách chưa thanh toán online cho vé này. Chưa giao túi.';

String pickupStateHint(PickupState s) => switch (s) {
      PickupState.eligible => 'Giao túi và thu tiền tại quầy.',
      PickupState.early => 'Chưa tới giờ nhận túi. Vẫn có thể giao nếu quán đã sẵn sàng.',
      PickupState.expired => 'Đã quá giờ nhận hơn 30 phút nên không giao được nữa.',
      PickupState.alreadyPicked => 'Vé này đã được xác nhận nhận túi trước đó.',
      PickupState.cancelled => 'Khách đã hủy vé này. Không giao túi.',
      PickupState.unpaid => unpaidHint,
      PickupState.unknown => 'Hãy cập nhật ứng dụng hoặc thử lại sau. Chưa giao túi.',
    };

/// A ticket that is not the store's, or a code that matches nothing, reads the same.
String verifyError(Failure f) => switch (f) {
      ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy vé này ở quán của bạn. Kiểm tra lại mã.',
      ServerFailure(code: 'RATE_LIMITED') => 'Quét quá nhanh. Đợi một chút rồi thử lại.',
      ServerFailure(code: 'FORBIDDEN') => 'Bạn không còn quyền với quán này.',
      _ => 'Chưa kiểm tra được vé. ${failureHint(f)}',
    };

String confirmError(Failure f) => switch (f) {
      ServerFailure(code: 'ALREADY_PICKED_UP') => 'Vé này vừa được xác nhận trên máy khác.',
      ServerFailure(code: 'PICKUP_WINDOW_CLOSED') => 'Đã quá giờ nhận hơn 30 phút nên không giao được nữa.',
      ServerFailure(code: 'PAYMENT_PENDING') => unpaidHint,
      ServerFailure(code: 'RESERVATION_CANCELLED') => 'Khách vừa hủy vé này. Không giao túi.',
      ServerFailure(code: 'RATE_LIMITED') => 'Thao tác quá nhanh. Đợi một chút rồi thử lại.',
      _ => 'Chưa xác nhận được. ${failureHint(f)}',
    };

/// The 8-character backup code, typed any way: "7k3m 9qxp" → "7K3M9QXP".
String normalizeCode(String raw) => raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();

bool isBackupCode(String raw) => RegExp(r'^[A-Z0-9]{8}$').hasMatch(normalizeCode(raw));
