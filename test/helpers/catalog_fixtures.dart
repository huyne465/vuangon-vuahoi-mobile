import 'package:dio/dio.dart';
import 'package:vuangon_vuahoi/features/catalog/data/models/bag_model.dart';
import 'package:vuangon_vuahoi/features/catalog/domain/entities/bag.dart';

import 'fake_http_adapter.dart';

/// One bag as `GET /catalog/bags` returns it.
Map<String, dynamic> bagJson({
  String id = 'bag-1',
  String name = 'Túi bánh mì cuối ngày',
  String storeName = 'Lò Bánh Mây Chiều',
  String storeId = 'store-1',
  double? lat = 10.7781,
  double? lng = 106.7019,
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
        'id': storeId,
        'slug': 'lo-banh-may-chieu',
        'name': storeName,
        'address': '42 Lê Thánh Tôn, Phường Sài Gòn',
        'district': 'Quận 1',
        'lat': lat,
        'lng': lng,
      },
      'available': ?available,
    };

Bag bag({String id = 'bag-1', int quantityLeft = 6}) => BagModel.fromJson(bagJson(id: id, quantityLeft: quantityLeft));

/// Answers like the catalog API: the list is [items]; each detail is the same
/// bag with `available: true`, or 404 when [items] has no such id.
Object? Function(RequestOptions options) fakeCatalogApi(List<Map<String, dynamic>> items) => (options) {
      final path = options.uri.pathSegments; // [catalog, bags] or [catalog, bags, id]
      if (path.length == 2) return {'date': '2026-12-07', 'items': items};
      for (final item in items) {
        if (item['id'] == path[2]) return {...item, 'available': true};
      }
      return const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'bag not found'});
    };
