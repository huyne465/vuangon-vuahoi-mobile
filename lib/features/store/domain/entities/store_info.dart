import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/me.dart';

/// A store as its member sees it, from `GET /store/:storeId`.
class StoreInfo extends Equatable {
  const StoreInfo({
    required this.id,
    required this.slug,
    required this.name,
    required this.address,
    required this.district,
    required this.status,
    required this.role,
  });
  final String id;
  final String slug;
  final String name;
  final String address;
  final String? district;

  /// As the API says it: `DRAFT`, `ACTIVE`, ...
  final String status;
  final StoreRole role;

  String get fullAddress => district == null ? address : '$address, $district';

  @override
  List<Object?> get props => [id, slug, name, address, district, status, role];
}
