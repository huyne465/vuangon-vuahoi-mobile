import 'package:vuangon_vuahoi/features/catalog/data/models/bag_model.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag.dart';

/// One bag as `GET /catalog/bags` returns it.
Map<String, dynamic> bagJson({
  String id = 'bag-1',
  String name = 'Túi bánh mì cuối ngày',
  String storeName = 'Lò Bánh Mây Chiều',
  int quantityLeft = 6,
  bool? available,
}) =>
    {
      'id': id,
      'name': name,
      'description': 'Bánh mì ổ và bánh mì đặc ruột còn lại trong ngày.',
      'allergens': null,
      'category': 'bakery',
      'originalPrice': 70000,
      'salePrice': 29000,
      'quantityLeft': quantityLeft,
      'pickupStart': '2026-12-07T12:00:00.000Z',
      'pickupEnd': '2026-12-07T14:00:00.000Z',
      'bookingClosesAt': '2026-12-07T11:45:00.000Z',
      'image': {
        'sm': 'https://cdn.test/$id/sm.webp',
        'md': 'https://cdn.test/$id/md.webp',
        'lg': 'https://cdn.test/$id/lg.webp',
      },
      'store': {
        'id': 'store-1',
        'slug': 'lo-banh-may-chieu',
        'name': storeName,
        'address': '42 Lê Thánh Tôn, Phường Sài Gòn',
        'district': 'Quận 1',
        'lat': 10.7781,
        'lng': 106.7019,
      },
      'available': ?available,
    };

Bag bag({String id = 'bag-1', int quantityLeft = 6}) => BagModel.fromJson(bagJson(id: id, quantityLeft: quantityLeft));
