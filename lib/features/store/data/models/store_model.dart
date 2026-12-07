import '../../../auth/domain/entities/me.dart';
import '../../domain/entities/store_info.dart';

class StoreModel extends StoreInfo {
  const StoreModel({
    required super.id,
    required super.slug,
    required super.name,
    required super.address,
    required super.district,
    required super.status,
    required super.role,
  });

  factory StoreModel.fromJson(Map<String, dynamic> json) => StoreModel(
        id: json['id'] as String,
        slug: json['slug'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
        district: json['district'] as String?,
        status: json['status'] as String,
        role: json['role'] == 'owner' ? StoreRole.owner : StoreRole.staff,
      );
}
