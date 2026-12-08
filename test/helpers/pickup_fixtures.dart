import 'package:dio/dio.dart';

import 'fake_http_adapter.dart';

/// `{state, reservation}` as the store endpoints return it. Pickup is [startsIn] from now.
Map<String, Object?> pickupJson({
  String state = 'eligible',
  String status = 'reserved',
  int quantity = 2,
  Duration startsIn = const Duration(minutes: -10),
  String? paymentMethod,
}) {
  final start = DateTime.now().toUtc().add(startsIn);
  return {
    'state': state,
    'reservation': {
      'id': 'res-1',
      'code': '7K3M9QXP',
      'status': status,
      'quantity': quantity,
      'unitPrice': 30000,
      'totalPrice': 30000 * quantity,
      'pickupStart': start.toIso8601String(),
      'pickupEnd': start.add(const Duration(hours: 2)).toIso8601String(),
      'bagName': 'Túi bánh mì cuối ngày',
      'buyer': {'fullName': 'Trần Thị Lan', 'phone': '+84987654321'},
      'paymentMethod': ?paymentMethod,
      if (paymentMethod != null) 'amountDue': paymentMethod == 'cash' ? 30000 * quantity : 0,
      'pickedUpAt': status == 'picked_up' ? start.toIso8601String() : null,
      'pickedUpQuantity': status == 'picked_up' ? quantity : null,
    },
  };
}

/// The store pickup endpoints: verify answers [verify] (a body or a [FakeReply]), confirm answers [confirm],
/// by default the same ticket picked up with the quantity sent.
Object? Function(RequestOptions options) fakePickupApi({
  Object? verify,
  Object? confirm,
}) =>
    (options) {
      if (options.path.endsWith('/pickups/verify')) return verify ?? pickupJson();
      if (options.path.endsWith('/confirm')) {
        if (confirm != null) return confirm;
        final q = (options.data as Map)['quantity'] as int;
        return pickupJson(state: 'already_picked', status: 'picked_up', quantity: q);
      }
      return null;
    };
