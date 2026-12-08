import '../../../core/error/failures.dart';
import '../../../core/widgets/status_message.dart';
import '../domain/entities/store_orders.dart';

/// The list's filter: waiting for pickup, handed over, or everything else (no-show and cancelled).
enum OrderFilter {
  waiting('Chờ nhận', 'Chưa có đơn nào chờ nhận.'),
  picked('Đã nhận', 'Chưa có đơn nào được nhận.'),
  other('Khác', 'Không có đơn không đến hay đã hủy.');

  const OrderFilter(this.label, this.empty);
  final String label;
  final String empty;

  bool matches(OrderStatus s) => switch (this) {
    waiting => s == OrderStatus.reserved,
    picked => s == OrderStatus.pickedUp,
    other => s == OrderStatus.noShow || s == OrderStatus.cancelled,
  };
}

String orderStatusLabel(OrderStatus s) => switch (s) {
  OrderStatus.reserved => 'Chờ nhận',
  OrderStatus.pickedUp => 'Đã nhận',
  OrderStatus.noShow => 'Không đến',
  OrderStatus.cancelled => 'Đã hủy',
};

/// "Đã hủy" plus the store's reason, when the store cancelled.
String cancelledLabel(StoreOrder o) {
  if (o.cancelledBy != 'store') return orderStatusLabel(OrderStatus.cancelled);
  final reason = CancelReason.values.where((r) => r.wire == o.cancelReason);
  return reason.isEmpty
      ? 'Quán đã hủy'
      : 'Quán đã hủy · ${reason.first.label}';
}

/// What to say when a cancel fails.
String cancelError(Failure failure) => switch (failure) {
  ServerFailure(code: 'FORBIDDEN') => 'Chỉ chủ quán được hủy đơn',
  ServerFailure(code: 'CANCEL_NOT_ALLOWED') => 'Đơn này không còn hủy được',
  ServerFailure(code: 'RESERVATION_NOT_FOUND') => 'Không tìm thấy đơn này',
  _ => failureHint(failure),
};

/// "3 vé · 6 túi · 180.000đ"
String totalsLine(
  OrderTotals t,
  String Function(int) money, {
  bool amount = true,
}) =>
    '${t.tickets} vé · ${t.bags} túi${amount ? ' · ${money(t.amountVnd)}' : ''}';
