import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/catalog.dart';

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

/// In-memory catalog for widget tests; records the last filters it was asked for.
class FakeCatalog implements CatalogApi {
  FakeCatalog(this.items, {this.fail = false});
  List<Bag> items;
  bool fail;
  ({String? category, BagSort sort, String? q})? lastQuery;
  int calls = 0;

  @override
  Future<List<Bag>> bags({String? category, BagSort sort = BagSort.soonest, String? q}) async {
    calls++;
    lastQuery = (category: category, sort: sort, q: q);
    if (fail) throw Exception('offline');
    return items;
  }

  @override
  Future<Bag> bag(String id) async {
    if (fail) throw Exception('offline');
    return items.firstWhere((b) => b.id == id);
  }
}

/// Render at a common phone size (360×800 logical px) instead of the 800×600 test default.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}
