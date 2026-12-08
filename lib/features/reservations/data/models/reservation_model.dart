import '../../../catalog/data/models/bag_model.dart';
import '../../domain/entities/reservation.dart';

/// [Reservation] as `POST /reservations` and `/me/reservations[/:id]` return it.
class ReservationModel extends Reservation {
  const ReservationModel({
    required super.id,
    required super.code,
    required super.status,
    required super.quantity,
    required super.unitPrice,
    required super.totalPrice,
    required super.pickupStart,
    required super.pickupEnd,
    required super.bagId,
    required super.bagName,
    required super.imageMd,
    required super.store,
    super.qrToken,
    super.cancelledAt,
    super.holdExpiresAt,
    super.pickedUpAt,
    super.pickedUpQuantity,
    super.cancelledBy,
    super.cancelReason,
    super.issue,
    super.paymentMethod,
  });

  factory ReservationModel.fromJson(Map<String, dynamic> j) {
    final bag = j['bag'] as Map<String, dynamic>;
    return ReservationModel(
      id: j['id'] as String,
      code: j['code'] as String,
      qrToken: j['qrToken'] as String?,
      status: j['status'] as String,
      cancelledAt: switch (j['cancelledAt']) { final String t => DateTime.parse(t), _ => null },
      holdExpiresAt: switch (j['holdExpiresAt']) { final String t => DateTime.parse(t), _ => null },
      pickedUpAt: switch (j['pickedUpAt']) { final String t => DateTime.parse(t), _ => null },
      pickedUpQuantity: j['pickedUpQuantity'] as int?,
      cancelledBy: j['cancelledBy'] as String?,
      cancelReason: j['cancelReason'] as String?,
      issue: switch (j['issue']) {
        final Map<String, dynamic> i => ReservationIssue(status: i['status'] as String, note: i['note'] as String?),
        _ => null,
      },
      paymentMethod: j['paymentMethod'] as String?,
      quantity: j['quantity'] as int,
      unitPrice: j['unitPrice'] as int,
      totalPrice: j['totalPrice'] as int,
      pickupStart: DateTime.parse(j['pickupStart'] as String),
      pickupEnd: DateTime.parse(j['pickupEnd'] as String),
      bagId: bag['id'] as String,
      bagName: bag['name'] as String,
      imageMd: (bag['image'] as Map<String, dynamic>)['md'] as String,
      store: storeFromJson(j['store'] as Map<String, dynamic>),
    );
  }
}
