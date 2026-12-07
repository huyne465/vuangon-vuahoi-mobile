import '../../domain/entities/bag.dart';

/// The `store` object the API nests in bags and reservations.
Store storeFromJson(Map<String, dynamic> s) => Store(
      id: s['id'] as String,
      name: s['name'] as String,
      address: s['address'] as String,
      district: s['district'] as String?,
      lat: (s['lat'] as num?)?.toDouble(),
      lng: (s['lng'] as num?)?.toDouble(),
    );

/// [Bag] as `GET /catalog/bags[/:id]` returns it.
class BagModel extends Bag {
  const BagModel({
    required super.id,
    required super.name,
    required super.category,
    required super.originalPrice,
    required super.salePrice,
    required super.quantityLeft,
    required super.pickupStart,
    required super.pickupEnd,
    required super.bookingClosesAt,
    required super.imageMd,
    required super.imageLg,
    required super.store,
    super.description,
    super.allergens,
    super.available,
  });

  factory BagModel.fromJson(Map<String, dynamic> j) {
    final image = j['image'] as Map<String, dynamic>;
    return BagModel(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String?,
      allergens: j['allergens'] as String?,
      category: j['category'] as String,
      originalPrice: j['originalPrice'] as int,
      salePrice: j['salePrice'] as int,
      quantityLeft: j['quantityLeft'] as int,
      pickupStart: DateTime.parse(j['pickupStart'] as String),
      pickupEnd: DateTime.parse(j['pickupEnd'] as String),
      bookingClosesAt: DateTime.parse(j['bookingClosesAt'] as String),
      imageMd: image['md'] as String,
      imageLg: image['lg'] as String,
      store: storeFromJson(j['store'] as Map<String, dynamic>),
      // The list only returns bookable bags; the detail endpoint says so explicitly.
      available: j['available'] as bool? ?? true,
    );
  }
}
