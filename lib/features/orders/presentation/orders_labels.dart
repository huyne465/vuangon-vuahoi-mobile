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

/// "3 vé · 6 túi · 180.000đ"
String totalsLine(
  OrderTotals t,
  String Function(int) money, {
  bool amount = true,
}) =>
    '${t.tickets} vé · ${t.bags} túi${amount ? ' · ${money(t.amountVnd)}' : ''}';
