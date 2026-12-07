import 'package:equatable/equatable.dart';

import '../../../../core/location/geo.dart';

class Store extends Equatable {
  const Store({required this.id, required this.name, required this.address, this.district, this.lat, this.lng});
  final String id;
  final String name;
  final String address;
  final String? district;
  final double? lat;
  final double? lng;

  /// Null when the store has no coordinates yet.
  GeoPoint? get point => lat == null || lng == null ? null : GeoPoint(lat!, lng!);

  String get fullAddress => district == null ? address : '$address, $district';

  @override
  List<Object?> get props => [id, name, address, district, lat, lng];
}

/// A surplus bag on sale today. Prices are whole VND; times are instants (UTC).
class Bag extends Equatable {
  const Bag({
    required this.id,
    required this.name,
    required this.category,
    required this.originalPrice,
    required this.salePrice,
    required this.quantityLeft,
    required this.pickupStart,
    required this.pickupEnd,
    required this.bookingClosesAt,
    required this.imageMd,
    required this.imageLg,
    required this.store,
    this.description,
    this.allergens,
    this.available = true,
  });

  final String id;
  final String name;
  final String? description;
  final String? allergens;

  /// Backend category key: bakery, dinner, vegetarian, cafe, convenience.
  final String category;
  final int originalPrice;
  final int salePrice;
  final int quantityLeft;
  final DateTime pickupStart;
  final DateTime pickupEnd;

  /// Bookings close 15 minutes before pickup starts.
  final DateTime bookingClosesAt;
  final String imageMd;
  final String imageLg;
  final Store store;

  /// False when the detail endpoint says it can no longer be booked.
  final bool available;

  int get discountPercent => ((1 - salePrice / originalPrice) * 100).round();

  @override
  List<Object?> get props => [
        id, name, description, allergens, category, originalPrice, salePrice, quantityLeft, //
        pickupStart, pickupEnd, bookingClosesAt, imageMd, imageLg, store, available,
      ];
}
