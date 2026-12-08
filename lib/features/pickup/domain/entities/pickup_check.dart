import 'package:equatable/equatable.dart';

/// What the store should do with a scanned ticket, as the API's `state` says it.
enum PickupState {
  eligible,
  early,
  expired,
  alreadyPicked,
  cancelled,

  /// Waiting for online payment: do not hand over.
  unpaid,

  /// A state this app version does not know: never confirm.
  unknown;

  /// The store can hand the bags over (early is allowed, after a warning).
  bool get canConfirm => this == eligible || this == early;
}

/// A ticket as the counter sees it. Holds the buyer's name and phone: keep it out of logs.
class PickupTicket extends Equatable {
  const PickupTicket({
    required this.id,
    required this.code,
    required this.status,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.pickupStart,
    required this.pickupEnd,
    required this.bagName,
    required this.buyerName,
    required this.buyerPhone,
    this.pickedUpAt,
    this.pickedUpQuantity,
    this.paymentMethod,
    this.amountDue,
  });
  final String id;
  final String code;
  final String status;
  final int quantity;
  final int unitPrice;
  final int totalPrice;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final String bagName;
  final String? buyerName;
  final String? buyerPhone;
  final DateTime? pickedUpAt;
  final int? pickedUpQuantity;

  /// `online` or `cash`; null from servers that predate the choice (treated as pay at the counter).
  final String? paymentMethod;

  /// VND to collect at the counter for the whole ticket (0 when paid online); null when the server did not say.
  final int? amountDue;

  bool get isOnline => paymentMethod == 'online';
  bool get isCash => paymentMethod == 'cash';

  @override
  List<Object?> get props => [
    id,
    code,
    status,
    quantity,
    unitPrice,
    totalPrice,
    pickupStart,
    pickupEnd, //
    bagName,
    buyerName,
    buyerPhone,
    pickedUpAt,
    pickedUpQuantity,
    paymentMethod,
    amountDue,
  ];
}

class PickupCheck extends Equatable {
  const PickupCheck({required this.state, required this.ticket});
  final PickupState state;
  final PickupTicket ticket;

  @override
  List<Object?> get props => [state, ticket];
}
