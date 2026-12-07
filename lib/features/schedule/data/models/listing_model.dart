import '../../domain/entities/listing.dart';

/// [Listing] as `/store/:id/listings` returns it.
class ListingModel extends Listing {
  const ListingModel({
    required super.id,
    required super.templateId,
    required super.name,
    required super.salePrice,
    required super.quantityTotal,
    required super.quantityLeft,
    required super.booked,
    required super.pickupStart,
    required super.pickupEnd,
    required super.status,
    required super.bookable,
  });

  factory ListingModel.fromJson(Map<String, dynamic> j) => ListingModel(
    id: j['id'] as String,
    templateId: j['templateId'] as String,
    name: j['name'] as String,
    salePrice: j['salePrice'] as int,
    quantityTotal: j['quantityTotal'] as int,
    quantityLeft: j['quantityLeft'] as int,
    booked: j['booked'] as int,
    pickupStart: DateTime.parse(j['pickupStart'] as String),
    pickupEnd: DateTime.parse(j['pickupEnd'] as String),
    status: ListingStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => ListingStatus.unknown),
    bookable: j['bookable'] as bool,
  );

  static ScheduleDay dayFromJson(Map<String, dynamic> j) => ScheduleDay(
    date: j['date'] as String,
    items: [for (final l in j['items'] as List) ListingModel.fromJson(l as Map<String, dynamic>)],
    copied: j['copied'] as int?,
  );
}
