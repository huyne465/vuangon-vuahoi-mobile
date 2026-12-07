import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../domain/entities/listing.dart';

/// Most bags one listing may offer (the API's limit).
const maxListingQuantity = 200;

String listingChip(Listing l) => switch (l.status) {
  ListingStatus.closed => 'Đã đóng',
  ListingStatus.paused => 'Tạm dừng',
  _ when l.bookable => 'Đang bán',
  _ when l.quantityLeft == 0 => 'Hết túi',
  _ => 'Đã chốt đặt',
};

/// "Hôm nay · 07/12", "Ngày mai · 08/12", "Thứ 4 · 09/12".
String dayTitle(int offset, String date) {
  final d = DateTime.parse(date);
  final name = switch (offset) {
    0 => 'Hôm nay',
    1 => 'Ngày mai',
    _ => d.weekday == DateTime.sunday ? 'Chủ nhật' : 'Thứ ${d.weekday + 1}',
  };
  return '$name · ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
}

String copiedMessage(int copied) => copied == 0
    ? 'Không có túi nào để chép: hôm trước trống, túi đã có trong ngày, đang ngừng bán hoặc đã quá giờ.'
    : 'Đã chép $copied túi từ hôm trước.';

String scheduleError(Failure failure) => switch (failure) {
  ServerFailure(code: 'LISTING_EXISTS') => 'Túi này đã có trong ngày. Sửa số lượng thay vì thêm mới.',
  ServerFailure(code: 'TEMPLATE_ARCHIVED') => 'Túi này đang ngừng bán. Mở bán lại trong "Túi mẫu" trước.',
  ServerFailure(code: 'LISTING_CLOSED') => 'Ngày này đã qua, không sửa được nữa.',
  ServerFailure(code: 'LISTING_HAS_BOOKINGS') => 'Đã có khách đặt nên không đổi giờ lấy được.',
  ServerFailure(code: 'QUANTITY_BELOW_BOOKED') => 'Số lượng không được ít hơn số túi khách đã đặt.',
  ServerFailure(code: 'FORBIDDEN') => 'Chỉ chủ quán sửa được lịch bán.',
  ServerFailure(code: 'BAD_REQUEST') => 'Chưa hợp lệ: giờ lấy phải cách bây giờ hơn 15 phút, kết thúc sau bắt đầu.',
  _ => failureHint(failure),
};
