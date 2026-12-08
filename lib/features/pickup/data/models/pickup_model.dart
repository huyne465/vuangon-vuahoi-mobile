import '../../domain/entities/pickup_check.dart';

PickupState _state(String s) => switch (s) {
      'eligible' => PickupState.eligible,
      'early' => PickupState.early,
      'expired' => PickupState.expired,
      'already_picked' => PickupState.alreadyPicked,
      'cancelled' => PickupState.cancelled,
      'unpaid' => PickupState.unpaid,
      _ => PickupState.unknown,
    };

DateTime? _time(Object? t) => t is String ? DateTime.parse(t) : null;

/// `{state, reservation}` from `POST /store/:id/pickups/verify` and `.../:id/confirm`.
PickupCheck pickupCheckFromJson(Map<String, dynamic> j) {
  final r = j['reservation'] as Map<String, dynamic>;
  final buyer = r['buyer'] as Map<String, dynamic>;
  return PickupCheck(
    state: _state(j['state'] as String),
    ticket: PickupTicket(
      id: r['id'] as String,
      code: r['code'] as String,
      status: r['status'] as String,
      quantity: r['quantity'] as int,
      unitPrice: r['unitPrice'] as int,
      totalPrice: r['totalPrice'] as int,
      pickupStart: DateTime.parse(r['pickupStart'] as String),
      pickupEnd: DateTime.parse(r['pickupEnd'] as String),
      bagName: r['bagName'] as String,
      buyerName: buyer['fullName'] as String?,
      buyerPhone: buyer['phone'] as String?,
      pickedUpAt: _time(r['pickedUpAt']),
      pickedUpQuantity: r['pickedUpQuantity'] as int?,
      paymentMethod: r['paymentMethod'] as String?,
      amountDue: r['amountDue'] as int?,
    ),
  );
}
