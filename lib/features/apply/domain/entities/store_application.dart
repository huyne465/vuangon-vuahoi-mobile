import 'package:equatable/equatable.dart';

import '../../../../core/media/photo_picker.dart';

/// A request to open a store, from `/me/store-applications`.
class StoreApplication extends Equatable {
  const StoreApplication({
    required this.id,
    required this.status,
    required this.name,
    required this.category,
    required this.address,
    required this.phone,
    required this.taxCode,
    required this.createdAt,
    this.district,
    this.description,
    this.adminNote,
    this.storeId,
    this.photoUrls = const [],
  });
  final String id;

  /// pending, approved or rejected.
  final String status;
  final String name;

  /// Backend category key: bakery, dinner, vegetarian, cafe, convenience.
  final String category;
  final String address;
  final String? district;
  final String phone;
  final String? description;
  final String taxCode;
  final List<String> photoUrls;
  final String? adminNote;
  final String? storeId;
  final DateTime createdAt;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [
    id,
    status,
    name,
    category,
    address,
    district,
    phone,
    description,
    taxCode,
    photoUrls,
    adminNote,
    storeId,
    createdAt,
  ];
}

/// What the form sends: the text fields, plus 1-3 photos.
class ApplicationForm extends Equatable {
  const ApplicationForm({
    required this.name,
    required this.category,
    required this.address,
    required this.phone,
    required this.taxCode,
    required this.photos,
    this.district = '',
    this.description = '',
  });
  final String name;
  final String category;
  final String address;
  final String district;
  final String phone;
  final String description;
  final String taxCode;
  final List<PickedPhoto> photos;

  @override
  List<Object?> get props => [
    name,
    category,
    address,
    district,
    phone,
    description,
    taxCode,
    photos.map((p) => p.name).toList(),
  ];
}
