import '../../domain/entities/bag_template.dart';

/// [BagTemplate] as `/store/:id/templates` returns it.
class BagTemplateModel extends BagTemplate {
  const BagTemplateModel({
    required super.id,
    required super.name,
    required super.originalPrice,
    required super.salePrice,
    required super.archived,
    required super.hasPhoto,
    required super.imageMd,
    super.description,
    super.allergens,
  });

  factory BagTemplateModel.fromJson(Map<String, dynamic> j) => BagTemplateModel(
    id: j['id'] as String,
    name: j['name'] as String,
    description: j['description'] as String?,
    allergens: j['allergens'] as String?,
    originalPrice: j['originalPrice'] as int,
    salePrice: j['salePrice'] as int,
    archived: j['archived'] as bool,
    hasPhoto: j['hasPhoto'] as bool,
    imageMd: (j['image'] as Map<String, dynamic>)['md'] as String,
  );
}
