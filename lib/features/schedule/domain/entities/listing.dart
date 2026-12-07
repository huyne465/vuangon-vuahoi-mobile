import 'package:equatable/equatable.dart';

enum ListingStatus { open, paused, closed, unknown }

/// One bag template on one day of a store's schedule.
class Listing extends Equatable {
  const Listing({
    required this.id,
    required this.templateId,
    required this.name,
    required this.salePrice,
    required this.quantityTotal,
    required this.quantityLeft,
    required this.booked,
    required this.pickupStart,
    required this.pickupEnd,
    required this.status,
    required this.bookable,
  });

  final String id;
  final String templateId;
  final String name;
  final int salePrice;
  final int quantityTotal;
  final int quantityLeft;

  /// Taken by customers: held, paid, picked up or not shown.
  final int booked;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final ListingStatus status;

  /// Customers can book it right now.
  final bool bookable;

  @override
  List<Object?> get props => [id, quantityTotal, quantityLeft, booked, pickupStart, pickupEnd, status, bookable];
}

/// A store's schedule for one Vietnam day; [copied] is set when it came from a copy.
class ScheduleDay {
  const ScheduleDay({required this.date, required this.items, this.copied});
  final String date;
  final List<Listing> items;
  final int? copied;
}

/// What an owner sets for a listing. Times are Vietnam wall clock, "HH:mm".
class ListingDraft extends Equatable {
  const ListingDraft({
    required this.templateId,
    required this.quantity,
    required this.pickupStart,
    required this.pickupEnd,
  });
  final String templateId;
  final int quantity;
  final String pickupStart;
  final String pickupEnd;

  @override
  List<Object?> get props => [templateId, quantity, pickupStart, pickupEnd];
}
