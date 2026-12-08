import '../../domain/entities/store_orders.dart';

OrderStatus _status(String s) => switch (s) {
  'reserved' => OrderStatus.reserved,
  'picked_up' => OrderStatus.pickedUp,
  'no_show' => OrderStatus.noShow,
  _ => OrderStatus.cancelled,
};

OrderTotals _totals(Map<String, dynamic> j) => OrderTotals(
  tickets: j['tickets'] as int,
  bags: j['bags'] as int? ?? 0,
  amountVnd: j['amountVnd'] as int? ?? 0,
);

/// `GET /store/:id/reservations`: `{date, summary, items}`.
StoreOrders storeOrdersFromJson(Map<String, dynamic> j) {
  final s = j['summary'] as Map<String, dynamic>;
  return StoreOrders(
    toCollect: _totals(s['toCollect'] as Map<String, dynamic>),
    pickedUp: _totals(s['pickedUp'] as Map<String, dynamic>),
    noShow: _totals(s['noShow'] as Map<String, dynamic>),
    cancelled: _totals(s['cancelled'] as Map<String, dynamic>),
    items: [
      for (final i in (j['items'] as List).cast<Map<String, dynamic>>())
        StoreOrder(
          id: i['id'] as String,
          code: i['code'] as String,
          status: _status(i['status'] as String),
          quantity: i['quantity'] as int,
          pickedUpQuantity: i['pickedUpQuantity'] as int?,
          unitPrice: i['unitPrice'] as int,
          bagName: i['bagName'] as String,
          buyerName:
              (i['buyer'] as Map<String, dynamic>)['fullName'] as String?,
          pickupStart: DateTime.parse(i['pickupStart'] as String),
          pickupEnd: DateTime.parse(i['pickupEnd'] as String),
          cancelledBy: i['cancelledBy'] as String?,
          cancelReason: i['cancelReason'] as String?,
          paymentMethod: i['paymentMethod'] as String?,
        ),
    ],
  );
}
