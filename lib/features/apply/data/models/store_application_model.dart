import '../../domain/entities/store_application.dart';

class StoreApplicationModel extends StoreApplication {
  const StoreApplicationModel({
    required super.id,
    required super.status,
    required super.name,
    required super.category,
    required super.address,
    required super.phone,
    required super.taxCode,
    required super.createdAt,
    super.district,
    super.description,
    super.adminNote,
    super.storeId,
    super.photoUrls,
  });

  factory StoreApplicationModel.fromJson(Map<String, dynamic> json) =>
      StoreApplicationModel(
        id: json['id'] as String,
        status: json['status'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        address: json['address'] as String,
        district: json['district'] as String?,
        phone: json['phone'] as String,
        description: json['description'] as String?,
        taxCode: json['taxCode'] as String,
        photoUrls: [
          for (final u in json['photoUrls'] as List? ?? const []) u as String,
        ],
        adminNote: json['adminNote'] as String?,
        storeId: json['storeId'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
