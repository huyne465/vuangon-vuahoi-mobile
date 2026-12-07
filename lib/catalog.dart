import 'package:dio/dio.dart';

import 'core/utils/formatters.dart';

export 'core/utils/formatters.dart';

const categoryLabels = {
  'bakery': 'Bánh',
  'dinner': 'Bữa tối',
  'vegetarian': 'Món chay',
  'cafe': 'Cà phê',
  'convenience': 'Tiện lợi',
};

enum BagSort {
  soonest(null, 'Giờ nhận sớm nhất'),
  priceAsc('price_asc', 'Giá thấp đến cao'),
  priceDesc('price_desc', 'Giá cao đến thấp');

  const BagSort(this.param, this.label);
  final String? param;
  final String label;
}

class Store {
  const Store({required this.id, required this.name, required this.address, this.district});
  final String id;
  final String name;
  final String address;
  final String? district;

  String get fullAddress => district == null ? address : '$address, $district';
}

class Bag {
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

  factory Bag.fromJson(Map<String, dynamic> j) {
    final image = j['image'] as Map<String, dynamic>;
    final s = j['store'] as Map<String, dynamic>;
    return Bag(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String?,
      allergens: j['allergens'] as String?,
      category: j['category'] as String,
      originalPrice: j['originalPrice'] as int,
      salePrice: j['salePrice'] as int,
      quantityLeft: j['quantityLeft'] as int,
      pickupStart: DateTime.parse(j['pickupStart'] as String),
      pickupEnd: DateTime.parse(j['pickupEnd'] as String),
      bookingClosesAt: DateTime.parse(j['bookingClosesAt'] as String),
      imageMd: image['md'] as String,
      imageLg: image['lg'] as String,
      store: Store(
        id: s['id'] as String,
        name: s['name'] as String,
        address: s['address'] as String,
        district: s['district'] as String?,
      ),
      // The list only returns bookable bags; the detail endpoint says so explicitly.
      available: j['available'] as bool? ?? true,
    );
  }

  final String id;
  final String name;
  final String? description;
  final String? allergens;
  final String category;
  final int originalPrice;
  final int salePrice;
  final int quantityLeft;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final DateTime bookingClosesAt;
  final String imageMd;
  final String imageLg;
  final Store store;
  final bool available;

  int get discountPercent => ((1 - salePrice / originalPrice) * 100).round();
  String get pickupWindow => vnRange(pickupStart, pickupEnd);
}

class CatalogApi {
  CatalogApi(this._dio);
  final Dio _dio;

  Future<List<Bag>> bags({String? category, BagSort sort = BagSort.soonest, String? q}) async {
    final res = await _dio.get<Map<String, dynamic>>('/catalog/bags', queryParameters: {
      'category': ?category,
      'sort': ?sort.param,
      if (q != null && q.isNotEmpty) 'q': q,
    });
    return [for (final item in res.data!['items'] as List) Bag.fromJson(item as Map<String, dynamic>)];
  }

  Future<Bag> bag(String id) async {
    final res = await _dio.get<Map<String, dynamic>>('/catalog/bags/$id');
    return Bag.fromJson(res.data!);
  }
}
