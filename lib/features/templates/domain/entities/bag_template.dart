import 'package:equatable/equatable.dart';

/// What a store sells, with its prices (whole VND) and photo.
class BagTemplate extends Equatable {
  const BagTemplate({
    required this.id,
    required this.name,
    required this.originalPrice,
    required this.salePrice,
    required this.archived,
    required this.hasPhoto,
    required this.imageMd,
    this.description,
    this.allergens,
  });

  final String id;
  final String name;
  final String? description;
  final String? allergens;
  final int originalPrice;
  final int salePrice;
  final bool archived;

  /// False while the store's category default stands in.
  final bool hasPhoto;
  final String imageMd;

  @override
  List<Object?> get props => [id, name, description, allergens, originalPrice, salePrice, archived, hasPhoto, imageMd];
}

/// The editable fields of a template.
class TemplateInput extends Equatable {
  const TemplateInput({
    required this.name,
    required this.originalPrice,
    required this.salePrice,
    this.description,
    this.allergens,
  });
  final String name;
  final String? description;
  final String? allergens;
  final int originalPrice;
  final int salePrice;

  Map<String, Object?> toJson() => {
    'name': name,
    'description': description,
    'allergens': allergens,
    'originalPrice': originalPrice,
    'salePrice': salePrice,
  };

  @override
  List<Object?> get props => [name, description, allergens, originalPrice, salePrice];
}
