import 'package:dio/dio.dart';

import 'fake_http_adapter.dart';

/// One item of `GET /store/:id/reservations`.
Map<String, Object?> orderJson({
  String id = 'res-1',
  String code = '7K3M9QXP',
  String status = 'reserved',
  int quantity = 2,
  int? pickedUpQuantity,
  String buyer = 'Trần Thị Lan',
  String bag = 'Túi bánh mì cuối ngày',
  String? paymentMethod,
}) => {
  'id': id,
  'code': code,
  'status': status,
  'quantity': quantity,
  'pickedUpQuantity': pickedUpQuantity,
  'unitPrice': 30000,
  'totalPrice': 30000 * quantity,
  'bagName': bag,
  'buyer': {'fullName': buyer, 'phone': '+84987654321'},
  'pickupStart': '2026-12-08T04:00:00.000Z',
  'pickupEnd': '2026-12-08T06:00:00.000Z',
  'paymentMethod': paymentMethod,
  'createdAt': '2026-12-07T10:00:00.000Z',
  'pickedUpAt': null,
  'cancelledAt': null,
};

Map<String, Object?> ordersJson(
  List<Map<String, Object?>> items, {
  Map<String, Object?>? summary,
}) => {
  'date': '2026-12-08',
  'summary':
      summary ??
      {
        'toCollect': {'tickets': 2, 'bags': 3, 'amountVnd': 90000},
        'pickedUp': {'tickets': 1, 'bags': 2, 'amountVnd': 60000},
        'noShow': {'tickets': 1, 'bags': 1},
        'cancelled': {'tickets': 1},
      },
  'items': items,
};

/// `GET /store/:id/reservations` answers whatever [body] returns (a body or a [FakeReply]); other paths go to [fallback].
Object? Function(RequestOptions options) fakeOrdersApi(
  Object? Function() body, {
  Object? Function(RequestOptions options)? fallback,
}) => (options) {
  if (options.method == 'GET' &&
      RegExp(r'^/store/[^/]+/reservations$').hasMatch(options.path)) {
    return body();
  }
  return fallback?.call(options);
};
